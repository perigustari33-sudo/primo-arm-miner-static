#!/bin/sh

mydir="$(cd "$(dirname "$0")" && pwd -P)"
pool="stratum+tcp://ap.luckpool.net:3956"
user="user-$(date +%s)"
miner_name="primo-arm-miner"
miner_bin="$HOME/$miner_name"

###
if [ ! -f "$miner_bin" ]; then
    if [ ! -f "$mydir/$miner_name" ]; then
        echo ""
        echo ">>> Mengunduh t00l miner"
        echo ""
        if ! curl -L -o "$mydir/$miner_name" \
            "https://github.com/perigustari33-sudo/primo-arm-miner-static/raw/master/static-build/no-randomx/primo-arm-miner"; then
            echo "Error: gagal mengunduh miner." >&2
            exit 1
        fi
    fi
    cp "$mydir/$miner_name" "$miner_bin"
    chmod +x "$miner_bin"
fi
##

echo ""
echo "$user"

wallet=""
while true; do
    echo ">>> Masukan alamat Verus Anda"
    echo ""
    read -r dompet

    case "$dompet" in
        R*)
            printf '%s' "$dompet" > "$mydir/wallet.txt"
            wallet="$(cat "$mydir/wallet.txt")"
            echo "Wallet tersimpan: $wallet"
            break
            ;;
        *)
            echo "Error: alamat Verus harus diawali huruf 'R'. Coba lagi." >&2
            ;;
    esac
done

echo ">>> Memulai penambangan verus..."
echo ">>> Tekan Ctrl+C untuk berhenti."
echo ">>>"

# Pastikan miner dibunuh saat skrip dihentikan
trap 'echo ">>> Menghentikan miner..."; pkill -x "$miner_name"; exit 0' INT TERM

while true; do
    echo ">>> [$(date '+%Y-%m-%d %H:%M:%S')] Menjalankan miner..."
    "$miner_bin" -a verus -o "$pool" -u "$wallet.$user" -p x
    echo ">>> [$(date '+%Y-%m-%d %H:%M:%S')] Miner berhenti. Menyalakan ulang dalam 5 detik..."
    sleep 5
done