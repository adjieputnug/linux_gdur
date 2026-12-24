#!/usr/bin/env bash
set -euo pipefail

# --- Konfigurasi ---
SCRIPT_NAME="$(basename "$0")"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/gdu-root.desktop"
SHELL_RC_FILES=("$HOME/.bashrc" "$HOME/.zshrc")
GDU_IGNORE="/proc,/sys,/dev,/run"
[[ -d /sysroot ]] && GDU_IGNORE="$GDU_IGNORE,/sysroot"

# --- Fungsi Logging ---
info()  { echo -e "\e[1;34m[INFO]\e[0m  $*"; }
ok()    { echo -e "\e[1;32m[OK]\e[0m    $*"; }
warn()  { echo -e "\e[1;33m[WARN]\e[0m  $*"; }
error() { echo -e "\e[1;31m[ERROR]\e[0m $*" >&2; exit 1; }

show_usage() {
    cat << EOF
Penggunaan:
  ./$SCRIPT_NAME              Instalasi gdu, shortcut Start Menu, dan alias terminal (gdur)
  ./$SCRIPT_NAME --uninstall  Menghapus gdu, shortcut Start Menu, dan alias terminal
  ./$SCRIPT_NAME --help       Menampilkan pesan bantuan ini
EOF
}

check_not_root() {
    if [[ "$EUID" -eq 0 ]]; then
        error "Jangan jalankan skrip ini dengan sudo/root. Jalankan sebagai user biasa; skrip akan meminta sudo saat diperlukan."
    fi
}

find_brew() {
    if command -v brew &>/dev/null; then
        command -v brew
    elif [[ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]]; then
        echo "/home/linuxbrew/.linuxbrew/bin/brew"
    else
        echo ""
    fi
}

do_install() {
    check_not_root

    # 1. Pengecekan dependensi dasar
    info "Mengecek dependensi dasar..."
    local missing_deps=()
    for cmd in curl git sudo; do
        if ! command -v "$cmd" &>/dev/null; then
            missing_deps+=("$cmd")
        fi
    done

    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        warn "Dependensi berikut belum tersedia: ${missing_deps[*]}"
        if command -v apt-get &>/dev/null; then
            info "Menginstal dependensi via apt..."
            sudo apt-get update && sudo apt-get install -y "${missing_deps[@]}" build-essential procps file
        elif command -v dnf &>/dev/null; then
            info "Menginstal dependensi via dnf..."
            sudo dnf install -y "${missing_deps[@]}" procps-ng file
        elif command -v pacman &>/dev/null; then
            info "Menginstal dependensi via pacman..."
            sudo pacman -Sy --noconfirm "${missing_deps[@]}" base-devel procps-ng file
        elif command -v zypper &>/dev/null; then
            info "Menginstal dependensi via zypper..."
            sudo zypper install -y "${missing_deps[@]}" gcc make procps file
        elif command -v rpm-ostree &>/dev/null; then
            error "Dependensi (${missing_deps[*]}) tidak ditemukan di sistem OSTree / Immutable Linux. Pasang terlebih dahulu via rpm-ostree."
        else
            error "Silakan instal dependensi berikut secara manual terlebih dahulu: ${missing_deps[*]}"
        fi
    fi
    ok "Semua dependensi dasar terpenuhi."

    # 2. Pengecekan & Instalasi Homebrew
    local brew_bin
    brew_bin="$(find_brew)"

    if [[ -z "$brew_bin" ]]; then
        info "Homebrew tidak ditemukan. Memulai instalasi Homebrew..."
        sudo -v
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        brew_bin="/home/linuxbrew/.linuxbrew/bin/brew"
        [[ -x "$brew_bin" ]] || error "Instalasi Homebrew gagal. Binary brew tidak ditemukan di $brew_bin."
        ok "Homebrew berhasil diinstal."
    else
        ok "Homebrew sudah terpasang di: $brew_bin"
    fi

    # Muat environment Homebrew ke sesi skrip saat ini
    eval "$("$brew_bin" shellenv)"

    # Pastikan Homebrew terdaftar permanen di shell rc (~/.bashrc / ~/.zshrc) jika tidak dikelola sistem
    if [[ ! -f /etc/profile.d/brew.sh ]]; then
        for rc_file in "${SHELL_RC_FILES[@]}"; do
            if [[ -f "$rc_file" ]] && ! grep -q "brew shellenv" "$rc_file"; then
                info "Menambahkan PATH Homebrew ke $rc_file..."
                echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> "$rc_file"
            fi
        done
    fi

    # 3. Pengecekan & Instalasi gdu
    if brew list gdu &>/dev/null; then
        ok "Paket gdu sudah terinstal di Homebrew."
    else
        info "Menginstal gdu melalui Homebrew..."
        brew install gdu
        ok "Paket gdu berhasil diinstal."
    fi

    # Deteksi path absolut binary (gdu-go atau gdu)
    local gdu_bin
    gdu_bin="$(command -v gdu-go || command -v gdu || true)"
    if [[ -z "$gdu_bin" ]]; then
        error "Binary gdu/gdu-go tidak ditemukan di PATH setelah instalasi."
    fi
    ok "Binary ditemukan di: $gdu_bin"

    # 4. Membuat Desktop Shortcut (.desktop)
    info "Membuat shortcut Start Menu di $DESKTOP_FILE..."
    mkdir -p "$DESKTOP_DIR"

    cat << EOF > "$DESKTOP_FILE"
[Desktop Entry]
Name=GDU Disk Analyzer (Root)
Comment=Analyze disk usage with root privileges
Exec=sudo $gdu_bin -i $GDU_IGNORE /
Icon=drive-harddisk
Terminal=true
Type=Application
Categories=System;Utility;
EOF

    chmod 644 "$DESKTOP_FILE"

    if command -v update-desktop-database &>/dev/null; then
        update-desktop-database "$DESKTOP_DIR"
        ok "Database menu aplikasi berhasil diperbarui."
    else
        warn "Perintah 'update-desktop-database' tidak ditemukan; shortcut mungkin baru muncul setelah re-login."
    fi

    # 5. Menambahkan Alias Terminal (gdur) secara idempotent ke ~/.bashrc dan ~/.zshrc
    local alias_line="alias gdur=\"sudo $gdu_bin -i $GDU_IGNORE /\""
    for rc_file in "${SHELL_RC_FILES[@]}"; do
        if [[ -f "$rc_file" ]]; then
            if grep -q "^alias gdur=" "$rc_file"; then
                sed -i "s|^alias gdur=.*|$alias_line|" "$rc_file"
                ok "Alias 'gdur' di $rc_file diperbarui."
            else
                echo "$alias_line" >> "$rc_file"
                ok "Alias 'gdur' ditambahkan ke $rc_file."
            fi
        fi
    done

    echo ""
    ok "Instalasi selesai!"
    echo "   - Akses GUI/Menu : Buka Start Menu / Application Launcher lalu cari 'GDU Disk Analyzer (Root)'"
    echo "   - Akses Terminal : Jalankan 'source ~/.bashrc' (atau 'source ~/.zshrc' untuk Zsh) lalu ketik 'gdur'"
}

do_uninstall() {
    check_not_root
    info "Memulai proses uninstall GDU Disk Analyzer (Root)..."

    # 1. Hapus Desktop Shortcut
    if [[ -f "$DESKTOP_FILE" ]]; then
        rm -f "$DESKTOP_FILE"
        ok "Shortcut Start Menu ($DESKTOP_FILE) dihapus."
        if command -v update-desktop-database &>/dev/null; then
            update-desktop-database "$DESKTOP_DIR"
            ok "Database menu aplikasi diperbarui."
        fi
    else
        info "Shortcut Start Menu tidak ditemukan, dilewati."
    fi

    # 2. Hapus Alias Terminal (gdur) dari ~/.bashrc dan ~/.zshrc
    for rc_file in "${SHELL_RC_FILES[@]}"; do
        if [[ -f "$rc_file" ]] && grep -q "^alias gdur=" "$rc_file"; then
            sed -i '/^alias gdur=/d' "$rc_file"
            ok "Alias 'gdur' dihapus dari $rc_file."
        else
            info "Alias 'gdur' tidak ditemukan di $rc_file, dilewati."
        fi
    done

    # 3. Uninstall paket gdu dari Homebrew
    local brew_bin
    brew_bin="$(find_brew)"

    if [[ -n "$brew_bin" ]]; then
        eval "$("$brew_bin" shellenv)"
        if brew list gdu &>/dev/null; then
            info "Menghapus paket gdu melalui Homebrew..."
            brew uninstall gdu
            ok "Paket gdu berhasil dihapus."
        else
            info "Paket gdu tidak terinstal di Homebrew, dilewati."
        fi
    else
        warn "Homebrew tidak ditemukan; melewati penghapusan paket gdu."
    fi

    echo ""
    ok "Uninstall selesai!"
    echo "   - Jalankan 'unalias gdur 2>/dev/null; source ~/.bashrc' (atau '~/.zshrc' untuk Zsh) untuk membersihkan sesi terminal saat ini."
    echo "   - Catatan: Homebrew tidak ikut dihapus agar paket lain yang terpasang di Homebrew tetap aman."
}

# --- Main Argument Parser ---
case "${1:-}" in
    ""|--install)
        do_install
        ;;
    --uninstall|-u)
        do_uninstall
        ;;
    --help|-h)
        show_usage
        ;;
    *)
        warn "Argumen tidak dikenal: $1"
        show_usage
        exit 1
        ;;
esac