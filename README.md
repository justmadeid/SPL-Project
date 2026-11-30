# Pintu Kuliah: Sistem Pakar Kelayakan KIP Kuliah

Proyek akhir mata kuliah Sistem Pakar Lanjut (MIK226410), Magister Kecerdasan Artifisial, Universitas Gadjah Mada.

**Aplikasi (demo publik): https://pintu-kuliah.vercel.app**

> ⚠️ Prototipe untuk pembelajaran, bukan layanan resmi. Hasilnya bukan keputusan penerimaan KIP Kuliah. Gunakan data fiktif saat mencoba.

## Anggota kelompok

| Nama | NIM |
|---|---|
| Rafel Romero Hirawanto | 25/573260/PPA/07216 |
| Made Garda Setiawan | 25/573702/PPA/07218 |
| Taufik Nurrizqi | 25/573844/PPA/07225 |
| Muhammad Amridhan Mahdi | 25/575124/PPA/07270 |

Dosen pengampu: Dr. techn. Kabul Kurniawan, S.Kom., M.Cs.

## Resource

| Resource | Lokasi |
|---|---|
| Aplikasi yang didemokan | https://pintu-kuliah.vercel.app |
| T-Box (Turtle dan RDF/XML) | [docs/ontologi/tbox.ttl](docs/ontologi/tbox.ttl), [docs/ontologi/tbox.rdf](docs/ontologi/tbox.rdf) |
| A-Box (Turtle dan RDF/XML) | [docs/ontologi/abox.ttl](docs/ontologi/abox.ttl), [docs/ontologi/abox.rdf](docs/ontologi/abox.rdf) |
| Query SPARQL (.rq) atas T-Box + A-Box | [queries/](queries/): 8 query, hasilnya (CSV) dengan dan tanpa inferensi RDFS |
| Query Cypher (.cypher) untuk Neo4j | [queries/cypher/](queries/cypher/): 9 query, hasilnya (CSV) |
| Apps | [backend/](backend/) (FastAPI + mesin inferensi), [frontend/](frontend/) (React), [api/](api/) + [vercel.json](vercel.json) (deploy) |
| Basis aturan (63 aturan IF–THEN) | [backend/app/rules.py](backend/app/rules.py), rancangan: [Expert Project /Rules-Revisi.md](Expert%20Project%20/Rules-Revisi.md) |
| Sumber pengetahuan (regulasi) | [Pedoman Pendaftaran KIP Kuliah 2025](Expert%20Project%20/Pedoman-Pendaftaran-KIP-Kuliah-2025-v1-0_6fab51.pdf), [Persesjen Kemendikbudristek No. 13/2023](Expert%20Project%20/PERSESJEN-KEMENDIKBUDRISTEK-NOMOR-13-TAHUN-2023.pdf) |
| Dokumentasi lengkap | [Panduan PDF](docs/PANDUAN.pdf): cara menjalankan, cara pakai, membaca hasil dan data Neo4j, kaitan dengan teori RDFS dan forward chaining |

A-Box adalah snapshot hasil ekspor dari Neo4j; tidak otomatis mengikuti isi database. Skrip pendukung ontologi:

```bash
uv run --directory backend --with rdflib python ../docs/ontologi/ekspor_abox.py   # ekspor ulang A-Box dari Neo4j
uv run --with rdflib python docs/ontologi/ke_rdfxml.py                            # buat ulang versi .rdf
uv run --with rdflib --with owlrl python docs/ontologi/validasi.py                # cek domain/range + closure RDFS
uv run --with rdflib --with owlrl python queries/jalankan.py                       # jalankan 8 query SPARQL -> queries/hasil*/
```

## 1. Deskripsi

KIP Kuliah adalah bantuan pemerintah untuk calon mahasiswa dari keluarga tidak mampu. Syaratnya tersebar di beberapa dokumen regulasi dan memiliki urutan prioritas, pengecualian, serta besaran manfaat yang berbeda-beda, sehingga sulit diperiksa sendiri oleh calon pendaftar.

Pintu Kuliah adalah sistem pakar berbasis knowledge graph yang menilai apakah seorang calon mahasiswa layak menerima KIP Kuliah. Dari data pendaftar, sistem menyimpulkan:

- keputusan **layak / tidak layak**, beserta alasan gugur bila tidak layak;
- **jalur** kelayakan: kategori prioritas ekonomi (Prioritas 1–8) atau pertimbangan khusus (afirmasi);
- **dokumen** yang wajib disiapkan;
- **manfaat**: batas biaya pendidikan per semester, biaya hidup sesuai zona, dan masa beasiswa sesuai jenjang/profesi.

Setiap kesimpulan disertai **jejak aturan** (aturan mana yang menyala, dalam urutan apa) dan **sumber regulasinya**.

| Komponen wajib | Implementasi | Letak di repositori |
|---|---|---|
| Knowledge representation: ontologi dan KG domain | Ontologi KIP Kuliah di **Neo4j** (property graph): 19 kelas dalam hierarki `SUBKELAS_DARI`, instance referensi (kategori ekonomi, kondisi khusus, alasan gugur, dokumen, biaya pendidikan, zona biaya hidup, jenjang, program profesi, sumber). Padanan RDF/RDFS tersedia sebagai T-Box dan A-Box, dan bisa ditanya dengan SPARQL | [ontology.py](backend/app/ontology.py), [docs/ontologi/](docs/ontologi/), [queries/](queries/) |
| Rules IF–THEN dari pakar / sumber pengetahuan | **63 aturan** dalam 7 lapis (A–G) yang disusun dari Pedoman Pendaftaran KIP Kuliah 2025 dan Persesjen Kemendikbudristek No. 13/2023 (dasar hukum: Permendikbud No. 10/2020). Setiap aturan mencantumkan dokumen dan bagian yang dirujuk; 6 aturan turunan/negasi diberi keterangan asal | [rules.py](backend/app/rules.py), [Rules-Revisi.md](Expert%20Project%20/Rules-Revisi.md), bagian [Referensi](#referensi) |
| Reasoning / inferensi + penjelasan | **Forward chaining berstrata** sampai fixpoint. Setiap aturan yang menyala meninggalkan relasi `(:Pendaftar)-[:MEMICU {urutan, kesimpulan}]->(:Rule)` sebagai jejak penjelasan | [engine.py](backend/app/engine.py), [Hasil.tsx](frontend/src/pages/Hasil.tsx), [q03-jejak-penalaran.rq](queries/q03-jejak-penalaran.rq) |
| Metode tambahan (LLM) | **Gemini**: mengisi formulir dari cerita bebas, menjelaskan jejak aturan dalam bahasa sehari-hari, dan asisten tanya-jawab yang berpijak pada basis aturan. LLM tidak pernah mengambil keputusan; sistem pakar tetap inti | [llm.py](backend/app/llm.py) |
| README berisi cara menjalankan | Bagian [Menjalankan secara lokal](#menjalankan-secara-lokal) | file ini |

## 2. Cara kerja (workflow)

```mermaid
flowchart LR
    A[Pengguna mengisi formulir<br/>atau menulis cerita] -->|isian langsung, atau<br/>fakta diekstrak Gemini| B[Fakta pendaftar<br/>node :Pendaftar]
    B --> C[Mesin inferensi<br/>forward chaining berstrata]
    K[(Knowledge base Neo4j<br/>ontologi + 63 :Rule)] --> C
    C --> D[Fakta baru: kategori,<br/>alasan gugur, keputusan,<br/>dokumen, manfaat]
    C --> E[Jejak MEMICU<br/>urutan + kesimpulan]
    D --> F[Halaman hasil:<br/>kartu, manfaat, dokumen]
    E --> G[Jejak aturan + graf penalaran<br/>+ penjelasan Gemini]
```

1. **Knowledge base.** Saat aplikasi start, ontologi (kelas + instance referensi) dan 63 aturan dimuat ke Neo4j ([ontology.py](backend/app/ontology.py)). Setiap aturan disimpan sebagai node `:Rule` yang terhubung ke sumber regulasinya (`BERDASARKAN`) dan konsep yang disimpulkannya (`MENYIMPULKAN`).
2. **Working memory.** Isian formulir disimpan sebagai node `:Pendaftar` dengan properti fakta (tahun lulus, jenis kampus, akreditasi, data bansos, penghasilan, kondisi khusus, dan lainnya). Fakta juga bisa diisi dari cerita bebas: Gemini mengekstraknya, lalu pengguna memeriksa sebelum menilai.
3. **Inferensi.** Setiap aturan adalah query Cypher: bagian IF menjadi `WHERE`, bagian THEN menjadi `SET`/`MERGE` ([rules.py](backend/app/rules.py)). Mesin inferensi ([engine.py](backend/app/engine.py)) menjalankan aturan per strata sampai tidak ada aturan baru yang menyala (fixpoint). Stratifikasi diperlukan karena ada negasi (*negation as failure*, mis. C-10 "tidak ada prioritas yang cocok") dan agregat `MIN` (C-09 memilih prioritas tertinggi).

   | Lapis | Isi | Contoh |
   |---|---|---|
   | A | Fakta pembantu | A-01 selisih tahun lulus, A-06 penerima bansos, A-08 miskin berdasarkan penghasilan |
   | B | Validasi administrasi | B-02 lulus lebih dari 2 tahun, B-06 kelas eksekutif/karyawan |
   | C | Prioritas ekonomi | C-01 KIP SMA di PTN … C-08 miskin terbukti, C-09 tetapkan kategori |
   | D | Kondisi khusus | D-01 3T, Papua, bencana, dan lainnya |
   | E | Keputusan akhir | E-02 layak jalur ekonomi, E-03 layak pertimbangan khusus |
   | F | Dokumen wajib | F-01 kartu KIP SMA, F-06 SKTM |
   | G | Besaran manfaat | G-01 batas UKT Rp8 juta, G-07 biaya hidup zona C, G-10 masa beasiswa Sarjana, G-15 profesi dokter |

4. **Penjelasan.** Setiap aturan yang menyala dicatat sebagai relasi `MEMICU` dengan urutan dan kalimat kesimpulannya. Halaman hasil menampilkan jejak ini per lapis, lengkap dengan bagian JIKA/MAKA dan sumber regulasinya, serta subgraf Neo4j kasus tersebut. Gemini dapat menceritakan ulang jejak ini dengan bahasa sehari-hari; asisten tanya-jawab hanya menjawab dari aturan yang ada dan mengutip ID aturannya.
5. **Representasi RDF.** Ontologi yang sama tersedia sebagai T-Box/A-Box RDF dan divalidasi terhadap aturan entailment RDFS (rdfs2, rdfs3, rdfs7, rdfs9, rdfs11). Penjelasan lengkap ada di [Panduan PDF, bagian 6](docs/PANDUAN.pdf).

## 3. Hasil

### Pengujian 10 kasus

Sepuluh profil uji mencakup semua jalur keputusan. Semua profil bisa dicoba di aplikasi lewat **Beranda → Coba dengan profil contoh**.

| Kasus | Profil | Keputusan | Jalur | Aturan yang menyala |
|---|---|---|---|---|
| T1 | Rina, KIP SMA di PTN | Layak | Ekonomi – Prioritas 1 | A-01 A-02 A-08 B-01 C-01 C-08 B-08 C-09 D-02 E-02 F-00 F-01 G-01 G-07 G-10 |
| T2 | Bayu, KIP SMA di PTS, prodi B | Layak | Ekonomi – Prioritas 3 | A-01 A-03 B-01 C-03 B-08 C-09 D-02 E-02 F-00 F-01 G-03 G-07 G-10 |
| T3 | Yohana, orang asli Papua | Layak | Pertimbangan khusus | A-01 A-02 B-01 D-01 B-08 C-10 E-03 F-00 F-09 G-01 G-09 G-10 |
| T4 | Dimas, kelas karyawan + KKS | Tidak layak | Gugur administrasi (B-06) | A-01 A-02 A-06 B-01 B-06 C-02 B-09 C-09 D-02 E-01 |
| T5 | Salsa, penerima beasiswa APBD | Tidak layak | Gugur administrasi (B-07) | A-01 A-02 B-01 B-07 C-01 B-09 C-09 D-02 E-01 |
| T6 | Arif, tahun lulus 2027 | Tidak layak | Gugur administrasi (B-03) | A-01 A-02 B-03 B-09 C-10 D-02 E-01 |
| T7 | Nanda, SKTM di PTS | Layak | Ekonomi – Prioritas 8 | A-01 A-03 A-09 B-01 C-08 B-08 C-09 D-02 E-02 F-00 F-06 G-03 G-07 G-10 |
| T8 | Fajar, P3KE desil 2 + panti | Layak | Ekonomi – Prioritas 5 | A-01 A-02 A-07 A-08 B-01 C-05 C-07 C-08 B-08 C-09 D-02 E-02 F-00 F-03 G-01 G-07 G-10 |
| T9 | Putri, lulus 2022 | Tidak layak | Gugur administrasi (B-02) | A-01 A-02 B-02 C-01 B-09 C-09 D-02 E-01 |
| T10 | Gilang, calon dokter + DTKS | Layak | Ekonomi – Prioritas 2 | A-01 A-02 A-06 A-08 B-01 C-02 C-08 B-08 C-09 D-02 E-02 F-00 F-02 G-02 G-08 G-10 G-15 |

Kesepuluh kasus memberi keputusan yang sesuai harapan, baik di lingkungan lokal maupun di aplikasi publik (3–6 detik per penilaian).

Contoh membaca jejak (T10, Gilang): fakta DTKS membuat A-06 menyimpulkan *penerima bansos*, dan penghasilan keluarga membuat A-08 menyimpulkan *miskin berdasarkan penghasilan*; C-02 mencocokkan Prioritas 2 (bansos di PTN), C-08 mencocokkan Prioritas 8; C-09 memilih prioritas tertinggi (2); E-02 memutuskan *layak jalur ekonomi*; lapis F dan G menurunkan dokumen DTKS, batas UKT kedokteran, biaya hidup zona D, dan masa profesi dokter.

### Validasi ontologi

- T-Box 342 triple, A-Box 3.078 triple; semua predikat A-Box dideklarasikan di T-Box dan tidak ada pelanggaran domain/range (rdfs2/rdfs3).
- Closure RDFS (owlrl) menurunkan tipe `Entitas` untuk setiap pendaftar lewat rdfs9 + rdfs11 (`PendaftarLayak ⊑ Pendaftar ⊑ Entitas`).

### Query SPARQL atas T-Box + A-Box

Folder [queries/](queries/) berisi 8 query SPARQL. [jalankan.py](queries/jalankan.py) menjalankan setiap query dua kali: atas T-Box + A-Box apa adanya (3.420 triple), dan setelah closure RDFS (5.778 triple). Hasilnya disimpan sebagai CSV di [queries/hasil-tanpa-inferensi/](queries/hasil-tanpa-inferensi/) dan [queries/hasil/](queries/hasil/).

```bash
uv run --with rdflib --with owlrl python queries/jalankan.py
```

| Query | Pertanyaan | Baris tanpa / dengan inferensi | Temuan |
|---|---|---|---|
| [q01](queries/q01-inventaris.rq) | Berapa individu per kelas? | 14 / 16 kelas | Closure menambah kelas `Entitas` (rdfs9) dan `Manfaat` (rdfs3, dari range `MENDAPAT`) |
| [q02](queries/q02-aturan-per-sumber.rq) | Berapa rule yang merujuk tiap regulasi? | 2 / 2 | Pedoman 2025: 52 rule, Persesjen 13/2023: 22 rule (satu rule bisa merujuk keduanya) |
| [q03](queries/q03-jejak-penalaran.rq) | Bagaimana jejak penalaran Gilang (T10)? | 17 / 17 | Urutan, JIKA, kesimpulan, dan halaman/pasal sumber tiap rule, dibaca dari reifikasi `rdf:Statement` |
| [q04](queries/q04-keputusan-pendaftar.rq) | Apa keputusan setiap pendaftar? | 12 / 12 | 6 layak (5 jalur ekonomi, 1 pertimbangan khusus), 6 gugur dengan kode alasannya |
| [q05](queries/q05-entailment-rdfs.rq) | Apa yang ditambahkan reasoning RDFS? | semua `false` / `true` | Pendaftar bertipe `Entitas` (rdfs9) dan `BERKATEGORI` menurunkan `COCOK_PRIORITAS` (rdfs7) hanya setelah closure |
| [q06](queries/q06-cek-kelengkapan.rq) | Adakah kategori prioritas yang tidak disimpulkan rule mana pun? | 0 / 0 | Tidak ada: P1–P8 masing-masing punya rule |
| [q07](queries/q07-dokumen-wajib.rq) | Dokumen apa yang wajib disiapkan tiap pendaftar layak? | 6 / 6 | Data akun pendaftaran ditambah satu dokumen sesuai jalurnya |
| [q08](queries/q08-aturan-belum-memicu.rq) | Rule mana yang belum pernah memicu? | 20 / 20 | Umumnya rule manfaat untuk jenjang Diploma, profesi selain dokter, dan zona biaya hidup A/B, yang belum ada di kasus uji |

A-Box berisi pendaftar yang tersimpan saat ekspor, termasuk dua entri coba-coba (`Rina`, `ridwan`) di luar T1–T10.

### Query Cypher langsung di Neo4j

Data utama sistem ada di Neo4j, jadi pertanyaan yang sama juga tersedia sebagai query Cypher di [queries/cypher/](queries/cypher/). Setiap file `.cypher` bisa disalin ke Neo4j Browser (http://localhost:7474) atau dijalankan sekaligus dengan [jalankan.py](queries/cypher/jalankan.py), yang membaca koneksi dari `backend/.env` dan menyimpan hasilnya di [queries/cypher/hasil/](queries/cypher/hasil/).

```bash
uv run --directory backend python ../queries/cypher/jalankan.py
```

Hasil di bawah diambil dari database yang baru di-seed lalu diisi 10 kasus uji T1–T10.

| Query | Pertanyaan | Baris | Temuan |
|---|---|---|---|
| [c01](queries/cypher/c01-inventaris.cypher) | Berapa node per kelas ontologi? | 19 kelas | `INSTANCE_DARI` langsung vs. termasuk subkelas lewat `SUBKELAS_DARI*`: `Entitas` 0 → 128, `Manfaat` 0 → 21. Ini padanan rdfs9 yang dihitung saat query |
| [c02](queries/cypher/c02-aturan-per-sumber.cypher) | Berapa rule yang merujuk tiap regulasi? | 3 | Pedoman 2025: 52, Persesjen 13/2023: 22, Permendikbud 10/2020: 0 (hanya dasar hukum) |
| [c03](queries/cypher/c03-jejak-penalaran.cypher) | Bagaimana jejak penalaran Gilang (T10)? | 17 | Urutan dan kesimpulan dari properti relasi `MEMICU`, bagian regulasi dari properti `BERDASARKAN.bagian` |
| [c04](queries/cypher/c04-keputusan-pendaftar.cypher) | Apa keputusan setiap pendaftar? | 10 | Sama dengan tabel T1–T10 di atas: 6 layak, 4 gugur (B-02, B-03, B-06, B-07) |
| [c05](queries/cypher/c05-hierarki-kelas.cypher) | Bagaimana hierarki kelas ontologi? | 18 | Jalur tiap kelas sampai `Entitas`, mis. `PendaftarLayak ⊑ Pendaftar ⊑ Entitas` |
| [c06](queries/cypher/c06-cek-kelengkapan.cypher) | Adakah kategori prioritas tanpa rule? | 0 | Tidak ada: P1–P8 masing-masing punya rule (`NOT EXISTS`) |
| [c07](queries/cypher/c07-dokumen-wajib.cypher) | Dokumen apa yang wajib tiap pendaftar layak? | 6 | Data akun pendaftaran ditambah satu dokumen sesuai jalurnya |
| [c08](queries/cypher/c08-aturan-belum-memicu.cypher) | Rule mana yang belum pernah memicu oleh T1–T10? | 22 | Batas cakupan kasus uji: Diploma, profesi selain dokter, zona A/B, Prioritas 4 dan 6, dan lainnya |
| [c09](queries/cypher/c09-subgraf-penalaran.cypher) | Seperti apa graf penalaran Gilang? | 29 jalur | Untuk tampilan graf di Neo4j Browser: rule yang memicu beserta sumbernya, kategori, keputusan, dokumen, dan manfaat |

### Tampilan

| Hasil penilaian | Jejak aturan |
|---|---|
| ![Kartu hasil](docs/img/06-hasil-kartu.jpg) | ![Jejak aturan](docs/img/07-hasil-jejak.jpg) |
| **Graf penalaran** | **Asisten (Gemini)** |
| ![Graf penalaran](docs/img/09-hasil-graf.jpg) | ![Asisten](docs/img/10-asisten.jpg) |

## 4. Kesimpulan

- Pintu Kuliah memenuhi komponen sistem pakar: **knowledge base** (ontologi + 63 aturan di Neo4j), **working memory** (fakta pendaftar), **mesin inferensi** (forward chaining berstrata), **fasilitas penjelasan** (jejak `MEMICU`, graf penalaran), dan **antarmuka pengguna**.
- Menyimpan aturan sebagai node di knowledge graph membuat setiap keputusan dapat ditelusuri sampai ke pasal/halaman regulasi sumbernya.
- Stratifikasi membuat aturan dengan negasi dan agregat (`MIN`) tetap deterministik; seluruh 10 kasus uji memberi keputusan yang benar.
- LLM (Gemini) meningkatkan kemudahan pakai (isi formulir dari cerita, penjelasan, tanya-jawab) tanpa mengambil alih keputusan.
- **Keterbatasan dan pengembangan.** Basis aturan mengikuti kerangka KIP Kuliah **periode 2025**. Sejak Februari 2026, Permendiktisaintek No. 2/2026 mencabut Permendikbud 10/2020 untuk pendidikan tinggi dan memakai DTSEN (kelompok sangat miskin s.d. rentan miskin) serta batas penghasilan ≤ UMP. Karena basis pengetahuan terpisah dari mesin inferensi, pembaruan cukup dilakukan dengan mengganti node `:Rule` dan sumbernya.

## Demo singkat (±5 menit)

Bisa di https://pintu-kuliah.vercel.app atau di lokal (http://localhost:5173).

1. **Kasus layak (T10, Gilang).** Beranda → *Coba dengan profil contoh* → Gilang (calon dokter + DTKS) → nilai. Hasil: **Layak, jalur ekonomi Prioritas 2**, batas UKT Rp12.000.000/semester, biaya hidup zona D, dokumen bukti DTKS.
2. **Jejak aturan.** Tunjukkan rantai A-06 (penerima bansos) → C-02 (Prioritas 2) dan C-08 (Prioritas 8) → C-09 (pilih prioritas tertinggi, `MIN`) → E-02 (layak). Setiap baris menampilkan JIKA/MAKA dan halaman Pedoman/pasal Persesjen.
3. **Graf penalaran.** Tab graf menampilkan subgraf Neo4j: pendaftar, rule yang memicu (`MEMICU`), dan konsep yang disimpulkan.
4. **Kasus gugur (T9, Putri, lulus 2022).** Hasil: **Tidak layak**, B-02 lulus lebih dari 2 tahun sebelum pendaftaran (Pedoman hal. 9 butir 2).
5. **Gemini.** Tulis cerita di Beranda, mis. *"Saya lulus SMA 2025, diterima di prodi Informatika UGM, keluarga terdata DTKS, penghasilan ayah 2 juta sebulan"* → *Isi formulir dari cerita*; field yang diisi AI ditandai stabilo. Lalu tanyakan ke asisten, mis. *"Kenapa saya masuk prioritas 2?"*, yang menjawab dengan mengutip ID aturan.
6. **Aturan & sumber.** Halaman ini menampilkan 63 aturan per lapis beserta sumber regulasinya.

## Menjalankan secara lokal

### Prasyarat
- Python 3.11+ dan [uv](https://docs.astral.sh/uv/)
- Node.js 18+
- Neo4j 5 (Neo4j Desktop, atau Docker)

### 1. Siapkan Neo4j

**Neo4j Desktop:** buat instance baru (atau pakai yang sudah ada), jalankan (*Start*), lalu catat password-nya. Pakai `bolt://127.0.0.1:7687` (bukan `localhost`, yang di macOS bisa mengarah ke IPv6 dan ditolak).

**Alternatif Docker:**
```bash
docker run -d --name kipk-neo4j -p 7474:7474 -p 7687:7687 -e NEO4J_AUTH=neo4j/password-anda neo4j:5
```

### 2. Backend
```bash
cd backend
cp .env.example .env
```
Isi `NEO4J_PASSWORD` (dan `NEO4J_URI` bila berbeda). Untuk fitur AI, isi `GEMINI_API_KEY` dari [Google AI Studio](https://aistudio.google.com/apikey). Tanpa key, sistem pakar tetap berjalan penuh; hanya fitur AI yang nonaktif.

```bash
uv sync
uv run uvicorn app.main:app --port 8000 --reload
```
Saat start, backend otomatis memuat ontologi dan 63 aturan ke Neo4j. Cek status di http://localhost:8000/api/health.

### 3. Frontend
```bash
cd frontend
npm install
npm run dev
```
Buka http://localhost:5173.

Konfigurasi rahasia tidak disimpan di Git. Gunakan `backend/.env.example` sebagai template.

### Mencoba
- Beranda → **Coba dengan profil contoh**: 10 kasus uji (T1–T10).
- Beranda → tulis cerita → **Isi formulir dari cerita** (butuh Gemini). Field yang diisi AI ditandai stabilo kuning.
- Halaman hasil → tab **Graf penalaran** untuk melihat subgraf Neo4j kasus tersebut.
- Neo4j Browser (http://localhost:7474), contoh singkat di bawah; query lengkap ada di [queries/cypher/](queries/cypher/):

```cypher
// Jejak penalaran seorang pendaftar
MATCH (p:Pendaftar {nama: 'Gilang Permana'})-[m:MEMICU]->(r:Rule)-[:BERDASARKAN]->(s:Sumber)
RETURN m.urutan, r.id, m.kesimpulan, s.kode ORDER BY m.urutan;

// Hierarki kelas ontologi
MATCH path = (:Kelas)-[:SUBKELAS_DARI*]->(:Kelas {nama: 'Entitas'}) RETURN path;
```

## Deploy (demo publik)

Demo berjalan di **Vercel** (frontend statis + backend FastAPI sebagai Vercel Function, region Singapura) dengan database **Neo4j AuraDB Free**. Konfigurasinya ada di [vercel.json](vercel.json), [api/index.py](api/index.py), dan [requirements.txt](requirements.txt). Variabel lingkungan di Vercel: `PUBLIC_DEMO=true` (seed sekali saat request pertama, `/api/seed` ditolak), `PUBLIC_LLM=true` (Gemini aktif), `NEO4J_URI`, `NEO4J_USER`, `NEO4J_PASSWORD`, `NEO4J_DATABASE`, `GEMINI_API_KEY`. Alternatif container tunggal tersedia lewat [Dockerfile](Dockerfile).

## Arsitektur kode

```
React + Vite + Tailwind (frontend/)  ──/api──▶  FastAPI (backend/)  ──Bolt──▶  Neo4j
                                                    │
                                                    └──▶ Gemini API (opsional)
```

- `backend/app/ontology.py`: T-Box dan instance referensi, dimuat ke Neo4j.
- `backend/app/rules.py`: basis aturan IF–THEN (IF = `WHERE` Cypher, THEN = `SET`/`MERGE`).
- `backend/app/engine.py`: forward chaining per strata, perakitan hasil, dan subgraf penjelasan.
- `backend/app/llm.py`: ekstraksi fakta, penjelasan, dan asisten berbasis Gemini.
- `frontend/src/pages`: Beranda, Cek kelayakan, Hasil, Aturan & sumber; asisten tersedia di semua halaman.

| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/api/health` | Status Neo4j dan Gemini |
| GET | `/api/presets` | Profil contoh T1–T10 |
| POST | `/api/evaluasi` | Jalankan inferensi untuk satu pendaftar |
| GET | `/api/hasil/{id}` / `/api/hasil/{id}/graf` | Hasil dan subgraf penjelasan |
| GET | `/api/aturan` / `/api/ontologi/graf` | Basis aturan dan graf ontologi |
| POST | `/api/llm/ekstrak` / `/api/llm/penjelasan/{id}` / `/api/llm/tanya` | Fitur Gemini |

## Struktur repositori

| Path | Isi |
|---|---|
| `backend/app/` | `ontology.py` (T-Box + instance referensi), `rules.py` (63 aturan), `engine.py` (forward chaining), `llm.py` (Gemini), `presets.py` (kasus uji T1–T10), `main.py` (API), `config.py`, `db.py` |
| `backend/tests/` | Tes unit: validasi input dan mode demo publik |
| `frontend/src/` | Antarmuka React: `pages/` (Beranda, Cek, Hasil, Aturan), `components/`, `lib/` |
| `docs/ontologi/` | T-Box dan A-Box (`.ttl`, `.rdf`), skrip ekspor, konversi, dan validasi RDFS |
| `queries/` | 8 query SPARQL (`.rq`), `jalankan.py`, hasil CSV di `hasil/` dan `hasil-tanpa-inferensi/` |
| `queries/cypher/` | 9 query Cypher (`.cypher`) untuk Neo4j, `jalankan.py`, hasil CSV di `hasil/` |
| `docs/PANDUAN.pdf`, `docs/img/` | Panduan lengkap dan tangkapan layar |
| `Expert Project /` | Regulasi sumber (PDF) dan rancangan aturan `Rules-Revisi.md` |
| `api/index.py`, `vercel.json`, `requirements.txt`, `.vercelignore` | Deploy ke Vercel |
| `Dockerfile`, `render.yaml` | Alternatif deploy container |

## Referensi

Sumber pengetahuan (basis aturan):

1. Kementerian Pendidikan Tinggi, Sains, dan Teknologi. (2025). *Pedoman Pendaftaran KIP Kuliah Tahun 2025* (v1.0). Pusat Layanan Pembiayaan Pendidikan.
2. Sekretaris Jenderal Kemendikbudristek. (2023). *Peraturan Sekretaris Jenderal Nomor 13 Tahun 2023 tentang Petunjuk Pelaksanaan Program Indonesia Pintar Pendidikan Tinggi*.
3. Menteri Pendidikan dan Kebudayaan. (2020). *Peraturan Menteri Pendidikan dan Kebudayaan Nomor 10 Tahun 2020 tentang Program Indonesia Pintar*.
4. Menteri Pendidikan Tinggi, Sains, dan Teknologi. (2026). *Peraturan Menteri Pendidikan Tinggi, Sains, dan Teknologi Nomor 2 Tahun 2026* (regulasi pengganti; dibahas di bagian Kesimpulan, belum dipakai di basis aturan).

Metode:

5. W3C. (2014). *RDF Schema 1.1* dan *RDF 1.1 Semantics* (aturan entailment rdfs2, rdfs3, rdfs7, rdfs9, rdfs11). https://www.w3.org/TR/rdf-schema/
6. W3C. (2013). *SPARQL 1.1 Query Language*. https://www.w3.org/TR/sparql11-query/
7. Russell, S., & Norvig, P. (2020). *Artificial Intelligence: A Modern Approach* (4th ed.). Pearson. (forward chaining, negation as failure)

## Catatan

Aplikasi ini adalah alat bantu pembelajaran, bukan layanan resmi. Penetapan penerima KIP Kuliah dilakukan perguruan tinggi dan Kemdiktisaintek melalui https://kip-kuliah.kemdiktisaintek.go.id. Gunakan data fiktif saat mencoba demo publik.
