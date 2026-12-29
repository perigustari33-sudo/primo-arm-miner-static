# Primo ARM Miner — Static Build

Build **static** (`primo-arm-miner-static`) tersedia untuk ARM64:

- **Tidak memerlukan `libjansson`** — parser JSON sudah di-link statis ke dalam binary, jadi tidak perlu install `libjansson` di sistem.
- **Tidak memerlukan `libcurl` runtime terpisah** — sudah statis di dalam binary.
- **Cukup satu file binary** — bisa di-copy ke mana saja dan langsung dijalankan diterminal termux atau yang lainnya asalkan perangkatnya arm64.

## Sumber Asli

Proyek ini adalah turunan dari **Primo ARM Miner** oleh PrimoLab:

- **Sumber asli:** [github.com/PrimoLab/primo-arm-miner](https://github.com/PrimoLab/primo-arm-miner)
- **Website:** [primolab.dev](https://primolab.dev)

Build static ini hanya memaketkan ulang binary dari proyek asli; semua kredit, lisensi (GPL-3.0-or-later), dan ketentuan dev fee tetap mengikuti proyek asli.

## Memulai mining verus

Gunakan skrip interaktiv siapkan alamat dompet verus Anda

```bash
##
cd $HOME
curl -fsSL -o verus-vipor-ssl.sh \
  https://github.com/perigustari33-sudo/primo-arm-miner-static/raw/master/static-build/verus-vipor-ssl.sh

chmod 0755 verus-vipor-ssl.sh

# Jalankan
bash verus-vipor-ssl.sh
```

atau jalankan langsung di terminal/termux:

```bash
# 
cd $HOME
curl -fsSL -o primo-arm-miner-musl-static-arm64-1.1.1.tar.gz \
  https://github.com/perigustari33-sudo/primo-arm-miner-static/releases/download/primo-arm-miner-static/primo-arm-miner-musl-static-arm64-1.1.1.tar.gz

tar -xf primo-arm-miner-musl-static-arm64-1.1.1.tar.gz

# Pastikan executable
chmod 0755 primo-arm-miner

# Contoh penambangan Verus
./primo-arm-miner -a verus -o <pool anda> -u <alamat wallet>.<user> -p x

```

Untuk mining koin lain, sesuaikan pool dan ganti parameter `-a`:

| Algo | Contoh koin |
| --- | --- |
| `-a verus` | Verus (VRSC) |
| `-a randomx` | Monero (XMR) |
| `-a scrypt` | Dogecoin (DOGE), Litecoin (LTC) |
| `-a sha256d` | Bitcoin (BTC) |

## Menjalankan di Luar Termux

Build static bisa dijalankan **langsung dari shell Android** (mis. via `adb shell`, SSH, atau terminal emulator lain seperti Termius/JuiceSSH) **tanpa perlu masuk ke environment Termux**.

Syarat lokasi file:

| Lokasi | Bisa dijalankan? | Catatan |
| --- | --- | --- |
| `/data/local/tmp/` | ✅ Ya | Lokasi paling aman & disarankan |
| `/data/data/<pkg>/` | ✅ Ya | Untuk app dengan private storage |
| `/sdcard/`, `/storage/emulated/0/` | ❌ **Tidak** | Mount `noexec` — binary tidak bisa dieksekusi |
| `/system/`, `/vendor/` | ❌ Tidak | Read-only & butuh root |

Contoh:

```bash
# Push binary ke /data/local/tmp lalu jalankan via adb
adb push primo-arm-miner /data/local/tmp/
adb shell "chmod +x /data/local/tmp/primo-arm-miner"
adb shell "/data/local/tmp/primo-arm-miner -a verus \
  -o stratum+tcp://pool.verus.io:9998 \
  -u YOUR_VRSC_ADDRESS.worker -p x"
```

Atau dari terminal Android mana pun:

```bash
cd /data/local/tmp
./primo-arm-miner -a verus -o stratum+tcp://pool.verus.io:9998 -u YOUR_VRSC_ADDRESS.worker -p x
```

> **Penting:** Jangan letakkan binary di `/sdcard` atau `/storage/emulated/0`. Partisi tersebut di-mount dengan flag `noexec`, sehingga eksekusi akan gagal dengan error `Permission denied` meskipun file sudah `chmod +x`. Selalu gunakan `/data/local/tmp` atau direktori private app.

---

