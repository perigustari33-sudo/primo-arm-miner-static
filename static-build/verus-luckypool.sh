#!/bin/sh

mydir="$(cd "$(dirname "$0")" && pwd -P)"
pool="stratum+tcp://ap.luckpool.net:3956"
user="user-$(date +%s)"
miner_url="https://github.com/perigustari33-sudo/primo-arm-miner-static/raw/master/static-build/no-randomx/primo-arm-miner"

if [ ! -f "$HOME/primo-arm-miner" ]; then
    if [ ! -f "$mydir/primo-arm-miner" ]; then
        echo ""
        echo ">>> Mengunduh t00l miner"
        echo ""
        if ! curl -fL --retry 3 -o "$mydir/primo-arm-miner" "$miner_url"; then
            echo "Error: gagal mengunduh miner." >&2
            exit 1
        fi
    fi

    if ! cp "$mydir/primo-arm-miner" "$HOME/primo-arm-miner"; then
        echo "Error: gagal menyalin miner ke $HOME." >&2
        exit 1
    fi
fi

if [ ! -x "$HOME/primo-arm-miner" ] && ! chmod +x "$HOME/primo-arm-miner"; then
    echo "Error: gagal mengatur izin eksekusi miner." >&2
    exit 1
fi

is_valid_wallet() {
    wallet="$1"
    length=${#wallet}

    case "$wallet" in
        R[A-HJ-NP-Za-km-z1-9]*) ;;
        *) return 1 ;;
    esac

    if [ "$length" -lt 26 ] || [ "$length" -gt 35 ]; then
        return 1
    fi

    case "$wallet" in
        *[^A-HJ-NP-Za-km-z1-9]*) return 1 ;;
    esac

    return 0
}

wallet=""
if [ -f "$mydir/wallet.txt" ]; then
    wallet=$(cat "$mydir/wallet.txt")
fi

if ! is_valid_wallet "$wallet"; then
    while true; do
        echo ""
        echo ">>> Masukan alamat Verus Anda"
        echo ""
        read -r wallet

        if is_valid_wallet "$wallet"; then
            if ! printf '%s' "$wallet" > "$mydir/wallet.txt"; then
                echo "Error: gagal menyimpan alamat wallet." >&2
                exit 1
            fi
            echo "Wallet tersimpan: $wallet"
            break
        else
            echo "Error: alamat Verus harus diawali 'R' dan menggunakan format Base58 yang valid (26-35 karakter). Coba lagi." >&2
        fi
    done
else
    echo "Wallet tersimpan: $wallet"
fi

echo ""
echo "$user"
echo ">>> Memulai penambangan verus..."
echo ">>> Tekan Ctrl+C untuk berhenti."
echo ">>>"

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
