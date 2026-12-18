#!/bin/sh

mydir="$(cd "$(dirname "$0")" && pwd -P)"
pool="stratum+tcp://ap.luckpool.net:3956"
user="user-$(date +%s)"
###
 if [ ! -f "$HOME/primo-arm-miner" ]
then
 if [ ! -f "$mydir/primo-arm-miner" ]
then
echo ""
echo ">>> Mengunduh t00l miner"
echo ""
curl -O $mydir/primo-arm-miner https://github.com/perigustari33-sudo/primo-arm-miner-static/raw/master/static-build/no-randomx/primo-arm-miner
cp $mydir/primo-arm-miner $HOME/primo-arm-miner
chmod +x $HOME/primo-arm-miner
else
cp $mydir/primo-arm-miner $HOME/primo-arm-miner
chmod +x $HOME/primo-arm-miner
fi
fi
##
echo ""
echo "$user"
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
trap 'echo ">>> Menghentikan miner..."; pkill -x "primo-arm-miner"; exit 0' INT TERM

while true; do
    if ! pgrep -x "primo-arm-miner" > /dev/null; then
        echo ">>> [$(date '+%Y-%m-%d %H:%M:%S')] Menjalankan miner..."
        "$HOME/primo-arm-miner" -a verus -o "$pool" -u "$wallet.$user" -p x
        echo ">>> [$(date '+%Y-%m-%d %H:%M:%S')] Miner berhenti. Menyalakan ulang dalam 5 detik..."
        sleep 5
    else
        sleep 6
    fi
done

