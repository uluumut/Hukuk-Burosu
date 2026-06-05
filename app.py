from flask import Flask, render_template, request, redirect, url_for, flash
from config import SECRET_KEY, DB_TYPE
import db

app = Flask(__name__)
app.secret_key = SECRET_KEY


# ============================================================
# ANASAYFA / DASHBOARD
# ============================================================

@app.route("/")
def index():
    toplam_dava     = db.query("SELECT COUNT(*) AS sayi FROM dava", fetchone=True)["sayi"]
    aktif_dava      = db.query("SELECT COUNT(*) AS sayi FROM dava WHERE durum='Devam Ediyor'", fetchone=True)["sayi"]
    toplam_muvekkil = db.query("SELECT COUNT(*) AS sayi FROM muvekkil", fetchone=True)["sayi"]
    toplam_avukat   = db.query("SELECT COUNT(*) AS sayi FROM avukat WHERE aktif=true", fetchone=True)["sayi"]
    odenmemis       = db.query("SELECT COALESCE(SUM(tutar),0) AS toplam FROM fatura WHERE odeme_durumu!='Ödendi'", fetchone=True)["toplam"]
    yaklasan        = db.query("SELECT * FROM vw_yaklasandurusmalar ORDER BY durusma_tarihi, durusma_saati LIMIT 5")

    return render_template("index.html",
                           toplam_dava=toplam_dava,
                           aktif_dava=aktif_dava,
                           toplam_muvekkil=toplam_muvekkil,
                           toplam_avukat=toplam_avukat,
                           odenmemis=odenmemis,
                           yaklasan=yaklasan)


# ============================================================
# DAVALAR
# ============================================================

@app.route("/davalar")
def davalar():
    durum = request.args.get("durum", "")
    arama = request.args.get("arama", "")

    if durum and durum != "Devam Ediyor":
        sql = (
            "SELECT d.dava_id, d.dava_no, d.dava_turu, d.mahkeme_dairesi, d.acilis_tarihi, d.durum,"
            " m.ad||' '||m.soyad AS muvekkil_adi, a.ad||' '||a.soyad AS avukat_adi, ad.ad AS adliye_adi"
            " FROM dava d"
            " JOIN muvekkil m ON d.muvekkil_id = m.muvekkil_id"
            " JOIN avukat a ON d.sorumlu_avukat_id = a.avukat_id"
            " JOIN adliye ad ON d.adliye_id = ad.adliye_id"
            " WHERE d.durum = %s"
        )
        params = [durum]
    else:
        sql = "SELECT * FROM vw_aktifdavalar WHERE 1=1"
        params = []
        if arama:
            sql += " AND (dava_no ILIKE %s OR muvekkil_adi ILIKE %s OR avukat_adi ILIKE %s)"
            params += [f"%{arama}%", f"%{arama}%", f"%{arama}%"]

    davalar_list = db.query(sql, params)
    return render_template("davalar.html", davalar=davalar_list, durum=durum, arama=arama)


@app.route("/dava/<int:dava_id>")
def dava_detay(dava_id):
    dava = db.query(
        "SELECT d.*, m.ad||' '||m.soyad AS muvekkil_adi, a.ad||' '||a.soyad AS avukat_adi,"
        " ad.ad AS adliye_adi FROM dava d"
        " JOIN muvekkil m ON d.muvekkil_id = m.muvekkil_id"
        " JOIN avukat a ON d.sorumlu_avukat_id = a.avukat_id"
        " JOIN adliye ad ON d.adliye_id = ad.adliye_id"
        " WHERE d.dava_id = %s", [dava_id], fetchone=True)

    durusmalar = db.query(
        "SELECT du.*, ad.ad AS adliye_adi FROM durusma du"
        " JOIN adliye ad ON du.adliye_id = ad.adliye_id"
        " WHERE du.dava_id = %s ORDER BY du.durusma_tarihi DESC", [dava_id])

    belgeler = db.query(
        "SELECT b.*, a.ad||' '||a.soyad AS avukat_adi FROM belge b"
        " JOIN avukat a ON b.yukleyen_avukat_id = a.avukat_id"
        " WHERE b.dava_id = %s ORDER BY b.yuklenme_tarihi DESC", [dava_id])

    faturalar = db.query(
        "SELECT * FROM fatura WHERE dava_id = %s ORDER BY fatura_tarihi DESC", [dava_id])

    return render_template("dava_detay.html",
                           dava=dava, durusmalar=durusmalar,
                           belgeler=belgeler, faturalar=faturalar)


@app.route("/dava/ekle", methods=["GET", "POST"])
def dava_ekle():
    muvekkiller = db.query("SELECT muvekkil_id, ad, soyad FROM muvekkil ORDER BY ad")
    avukatlar   = db.query("SELECT avukat_id, ad, soyad FROM avukat WHERE aktif=true")
    adliyeler   = db.query("SELECT adliye_id, ad, il FROM adliye ORDER BY il, ad")

    if request.method == "POST":
        try:
            db.execute(
                "SELECT SP_YeniDavaAc(%s,%s,%s,%s,%s,%s,%s)",
                [
                    request.form["dava_no"],
                    request.form["muvekkil_id"],
                    request.form["avukat_id"],
                    request.form["adliye_id"],
                    request.form["dava_turu"],
                    request.form["mahkeme_dairesi"],
                    request.form.get("aciklama", ""),
                ]
            )
            flash("Dava başarıyla açıldı.", "success")
            return redirect(url_for("davalar"))
        except Exception as e:
            flash(f"Hata: {e}", "danger")

    return render_template("dava_ekle.html",
                           muvekkiller=muvekkiller,
                           avukatlar=avukatlar,
                           adliyeler=adliyeler)


@app.route("/dava/<int:dava_id>/kapat", methods=["POST"])
def dava_kapat(dava_id):
    try:
        db.execute(
            "UPDATE dava SET durum='Tamamlandı', kapanus_tarihi=CURRENT_DATE WHERE dava_id=%s",
            [dava_id])
        flash("Dava kapatıldı. Bekleyen duruşmalar otomatik iptal edildi.", "success")
    except Exception as e:
        flash(f"Hata: {e}", "danger")
    return redirect(url_for("dava_detay", dava_id=dava_id))


# ============================================================
# MÜVEKKİLLER
# ============================================================

@app.route("/muvekkiller")
def muvekkiller():
    arama = request.args.get("arama", "")
    if arama:
        rows = db.query(
            "SELECT * FROM muvekkil WHERE ad ILIKE %s OR soyad ILIKE %s OR tc_kimlik ILIKE %s ORDER BY ad",
            [f"%{arama}%", f"%{arama}%", f"%{arama}%"])
    else:
        rows = db.query("SELECT * FROM muvekkil ORDER BY ad")
    return render_template("muvekkiller.html", muvekkiller=rows, arama=arama)


@app.route("/muvekkil/ekle", methods=["GET", "POST"])
def muvekkil_ekle():
    if request.method == "POST":
        try:
            db.execute(
                "INSERT INTO muvekkil (tc_kimlik,ad,soyad,telefon,email,adres,muvekkil_tipi)"
                " VALUES (%s,%s,%s,%s,%s,%s,%s)",
                [
                    request.form["tc_kimlik"],
                    request.form["ad"],
                    request.form["soyad"],
                    request.form.get("telefon", ""),
                    request.form.get("email", ""),
                    request.form.get("adres", ""),
                    request.form.get("muvekkil_tipi", "Bireysel"),
                ]
            )
            flash("Müvekkil başarıyla eklendi.", "success")
            return redirect(url_for("muvekkiller"))
        except Exception as e:
            flash(f"Hata: {e}", "danger")
    return render_template("muvekkil_ekle.html")


@app.route("/muvekkil/<int:muvekkil_id>")
def muvekkil_detay(muvekkil_id):
    muvekkil = db.query(
        "SELECT * FROM muvekkil WHERE muvekkil_id = %s", [muvekkil_id], fetchone=True)

    davalar = db.query(
        "SELECT d.*, a.ad||' '||a.soyad AS avukat_adi FROM dava d"
        " JOIN avukat a ON d.sorumlu_avukat_id = a.avukat_id"
        " WHERE d.muvekkil_id = %s ORDER BY d.acilis_tarihi DESC", [muvekkil_id])

    borc = db.query(
        "SELECT COALESCE(SUM(tutar),0) AS toplam,"
        " COALESCE(SUM(CASE WHEN odeme_durumu='Ödendi' THEN tutar ELSE 0 END),0) AS odenen,"
        " COALESCE(SUM(CASE WHEN odeme_durumu!='Ödendi' THEN tutar ELSE 0 END),0) AS kalan"
        " FROM fatura WHERE muvekkil_id = %s", [muvekkil_id], fetchone=True)

    return render_template("muvekkil_detay.html", muvekkil=muvekkil, davalar=davalar, borc=borc)


# ============================================================
# AVUKATLAR
# ============================================================

@app.route("/avukatlar")
def avukatlar():
    rows = db.query("SELECT * FROM vw_avukatperformans ORDER BY toplam_dava DESC")
    return render_template("avukatlar.html", avukatlar=rows)


@app.route("/avukat/ekle", methods=["GET", "POST"])
def avukat_ekle():
    if request.method == "POST":
        try:
            db.execute(
                "INSERT INTO avukat (tc_kimlik,ad,soyad,baro_sicil_no,telefon,email,ise_baslama_tarihi,uzmanlik_alani)"
                " VALUES (%s,%s,%s,%s,%s,%s,%s,%s)",
                [
                    request.form["tc_kimlik"],
                    request.form["ad"],
                    request.form["soyad"],
                    request.form["baro_sicil_no"],
                    request.form.get("telefon", ""),
                    request.form["email"],
                    request.form["ise_baslama_tarihi"],
                    request.form["uzmanlik_alani"],
                ]
            )
            flash("Avukat başarıyla eklendi.", "success")
            return redirect(url_for("avukatlar"))
        except Exception as e:
            flash(f"Hata: {e}", "danger")
    return render_template("avukat_ekle.html")


# ============================================================
# DURUŞMALAR
# ============================================================

@app.route("/durusmalar")
def durusmalar():
    rows = db.query("SELECT * FROM vw_yaklasandurusmalar ORDER BY durusma_tarihi, durusma_saati")
    return render_template("durusmalar.html", durusmalar=rows)


@app.route("/durusma/ekle", methods=["GET", "POST"])
def durusma_ekle():
    davalar   = db.query("SELECT dava_id, dava_no FROM dava WHERE durum='Devam Ediyor' ORDER BY dava_no")
    adliyeler = db.query("SELECT adliye_id, ad, il FROM adliye ORDER BY il")

    if request.method == "POST":
        try:
            db.execute(
                "INSERT INTO durusma (dava_id,adliye_id,durusma_tarihi,durusma_saati,salon_no,notlar)"
                " VALUES (%s,%s,%s,%s,%s,%s)",
                [
                    request.form["dava_id"],
                    request.form["adliye_id"],
                    request.form["durusma_tarihi"],
                    request.form["durusma_saati"],
                    request.form["salon_no"],
                    request.form.get("notlar", ""),
                ]
            )
            flash("Duruşma başarıyla eklendi.", "success")
            return redirect(url_for("durusmalar"))
        except Exception as e:
            flash(f"Hata: {e}", "danger")

    return render_template("durusma_ekle.html", davalar=davalar, adliyeler=adliyeler)


# ============================================================
# FATURALAR
# ============================================================

@app.route("/faturalar")
def faturalar():
    rows = db.query("SELECT * FROM vw_odenmemisfaturalar ORDER BY gecikme_gunu DESC")
    return render_template("faturalar.html", faturalar=rows)


@app.route("/fatura/ekle", methods=["GET", "POST"])
def fatura_ekle():
    davalar = db.query("SELECT dava_id, dava_no, muvekkil_id FROM dava WHERE durum='Devam Ediyor'")
    if request.method == "POST":
        try:
            db.execute(
                "INSERT INTO fatura (dava_id,muvekkil_id,tutar,fatura_tarihi,son_odeme_tarihi,odeme_durumu,aciklama)"
                " VALUES (%s,%s,%s,%s,%s,%s,%s)",
                [
                    request.form["dava_id"],
                    request.form["muvekkil_id"],
                    request.form["tutar"],
                    request.form["fatura_tarihi"],
                    request.form["son_odeme_tarihi"],
                    request.form.get("odeme_durumu", "Ödenmedi"),
                    request.form.get("aciklama", ""),
                ]
            )
            flash("Fatura başarıyla eklendi.", "success")
            return redirect(url_for("faturalar"))
        except Exception as e:
            flash(f"Hata: {e}", "danger")
    return render_template("fatura_ekle.html", davalar=davalar)


@app.route("/fatura/<int:fatura_id>/odendi", methods=["POST"])
def fatura_odendi(fatura_id):
    db.execute("UPDATE fatura SET odeme_durumu='Ödendi' WHERE fatura_id=%s", [fatura_id])
    flash("Fatura ödendi olarak işaretlendi.", "success")
    return redirect(url_for("faturalar"))


# ============================================================
# ADLİYELER
# ============================================================

@app.route("/adliyeler")
def adliyeler():
    rows = db.query("SELECT * FROM adliye ORDER BY il, ad")
    return render_template("adliyeler.html", adliyeler=rows)


if __name__ == "__main__":
    app.run(debug=True)
