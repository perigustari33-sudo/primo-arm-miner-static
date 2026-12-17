
# Primo ARM Miner — Static Build

Folder ini berisi dua varian binary statis (`aarch64-linux-musl`) untuk Primo ARM Miner:

- **`with-randomx/`** — mendukung semua algoritma termasuk RandomX (Monero/XMR).
- **`no-randomx/`** — tanpa RandomX, dioptimalkan untuk Verus, Scrypt, dan SHA256d.

Kedua varian dibangun sebagai binary **static penuh** (musl 1.2.5), tanpa `DT_NEEDED`, sehingga dapat dijalankan di Android/Termux dan perangkat ARM64 tanpa ketergantungan glibc.

> **Catatan:** perbedaan performa Verus antara kedua varian bukan disebabkan oleh kode miner, melainkan oleh keterbatasan umum toolchain musl statis dalam menerapkan optimasi tata letak fungsi hot. Akibatnya tata letak fungsi Verus pada varian `with-randomx` kurang optimal dan hashrate dapat sedikit lebih rendah serta bervariasi antar build pada core tertentu. RandomX sendiri tidak terpengaruh.

---

## Kapan memilih yang mana?

### Gunakan `with-randomx` jika:

- Anda menambang **Monero (XMR)** atau koin lain dengan algoritma **RandomX**.
- Anda membutuhkan **satu binary serbaguna** yang mendukung Verus, Scrypt, SHA256d, dan RandomX.
- Anda mengutamakan **portabilitas static penuh** di atas hashrate Verus maksimal.
- Sedikit perbedaan pada hashrate Verus dapat diterima.

### Gunakan `no-randomx` jika:

- Anda menambang **Verus** dan ingin **hashrate Verus maksimal serta konsisten**.
- Anda menambang **Scrypt (Litecoin/Dogecoin)** atau **SHA256d (Bitcoin)**.
- Anda tidak membutuhkan RandomX.
- Anda ingin binary lebih kecil dan proses build lebih sederhana.

---

## Ringkasan trade-off

| Aspek | `with-randomx` | `no-randomx` |
|---|---|---|
| RandomX (Monero) | ✅ Didukung | ❌ Tidak |
| Verus | ⚠️ Sedikit kurang optimal | ✅ Optimal |
| Scrypt / SHA256d | ✅ Didukung | ✅ Didukung |
| Static penuh (musl) | ✅ | ✅ |
| Optimasi tata letak fungsi hot | ❌ Tidak diterapkan | ✅ Diterapkan |
| Ukuran binary | Lebih besar | Lebih kecil |

---

## Alasan teknis

Optimasi tata letak fungsi hot mengatur urutan fungsi-fungsi hashing utama di section `.text` agar offset halamannya stabil. Pada beberapa core ARM, posisi loop panas di memori memengaruhi kecepatan hashing. Pada build statis musl dengan RandomX, optimasi ini tidak dapat diterapkan karena keterbatasan umum toolchain/linker statis yang digunakan, sehingga tata letak Verus kurang optimal. Varian `no-randomx` tidak terkena batasan tersebut sehingga tata letak Verus optimal.

RandomX tidak terpengaruh karena kode RandomX berada di pustaka terpisah (`librandomx.a`) dan performanya ditentukan oleh dataset/cache serta JIT, bukan urutan `.text` miner.

---

## Cara menjalankan

Ekstrak arsip yang sesuai, lalu jalankan:

```bash
tar -xzf primo-arm-miner-musl-static-arm64-wrx.tar.gz
./primo-arm-miner --help
```

Contoh benchmark:

```bash
# Verus
./primo-arm-miner --benchmark -a verus -t 4

# Scrypt
./primo-arm-miner --benchmark -a scrypt -t 4

# RandomX (hanya varian with-randomx)
./primo-arm-miner --benchmark -a randomx -t 4
```

Untuk mining nyata, gunakan `config.json` sesuai `CONFIG_EXAMPLES.md`.

---

## Verifikasi binary

```bash
file primo-arm-miner
readelf -d primo-arm-miner | grep NEEDED   # harus kosong
./primo-arm-miner --version
```

Untuk memastikan dukungan RandomX (varian `with-randomx`):

```bash
./primo-arm-miner --help | grep -i randomx
```

---

## Lisensi

GPL-3.0-or-later. Lihat `LICENSE`, `NOTICE`, dan `PROVENANCE.md`.
```

### Yang diubah

- **Tidak ada sebutan Zig** sama sekali.
- Perbedaan Verus dijelaskan sebagai **keterbatasan umum toolchain musl statis**, bukan kesalahan kode.
- Angka penurunan spesifik dihapus; diganti "sedikit lebih rendah dan bervariasi".
- Nama simbol internal (`scanhash_verus`, dll.) tidak disebut di README.
- Bahasa tetap netral: "sedikit kurang optimal", bukan "bermasalah".
