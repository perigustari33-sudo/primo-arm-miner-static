#!/bin/sh

mydir="$(cd "$(dirname "$0")" && pwd -P)"
pool="stratum+ssl://sg.vipor.net:5140"
echo -n "worker$(date +%s)" > "$mydir/user.txt"
user="$(cat "$mydir/user.txt")"
miner_name="primo-arm-miner"
miner_bin="$HOME/$miner_name"
release_url="https://github.com/perigustari33-sudo/primo-arm-miner-static/releases/download/primo-arm-miner-static/primo-arm-miner-musl-static-arm64-1.1.1.tar.gz"
archive="$mydir/primo-arm-miner-musl-static-arm64-1.1.1.tar.gz"

###
if [ ! -f "$miner_bin" ]; then
    if [ ! -f "$mydir/$miner_name" ]; then
        echo ""
        echo ">>> Mengunduh miner dari GitHub Release"
        echo ""
        if ! curl -fsSL -o "$archive" "$release_url"; then
            echo "Error: gagal mengunduh miner." >&2
            exit 1
        fi
        echo ">>> Mengekstrak..."
        if ! tar -xf "$archive" -C "$mydir"; then
            echo "Error: gagal mengekstrak miner." >&2
            exit 1
        fi
        rm -f "$archive"
    fi
    cp "$mydir/$miner_name" "$miner_bin"
    chmod 0755 "$miner_bin"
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

echo ">>> Memulai penambangan verus dengan alamat $wallet ..."
echo ">>> Tekan Ctrl+C untuk berhenti."
echo ">>>"

# Pastikan miner dibunuh saat skrip dihentikan
trap 'echo ">>> Menghentikan miner..."; pkill -x "$miner_name"; exit 0' INT TERM

echo -e "while true; do\nif ! pgrep -f \"$miner_name\" 2>/dev/null\nthen\n    echo \">>> [\$(date '+%Y-%m-%d %H:%M:%S')] Menjalankan miner...\"\n$miner_bin -a verus -o \"$pool\" -u \"$wallet.$user\" -p x\n   echo \">>> [\$(date '+%Y-%m-%d %H:%M:%S')] Miner berhenti. Menyalakan ulang dalam 5 detik...\"\n else\necho \">>> miner sudah berjalan di proses lain...\"   \nfi\n    sleep 5\ndone" > "$mydir/miner-helper.sh"
bash "$mydir/miner-helper.sh"
