#!/data/data/com.termux/files/usr/bin/bash
#######################################################################
#  🖥️  TERMUX UBUNTU + XFCE4 + SYDONIA INSTALLER
#
#  Fonctionnalités :
#  - Suivi de progression par étapes (10 étapes)
#  - Gestion automatique des conflits de configuration (version mainteneur)
#    sur les mises à jour/paquets non-interactifs ciblés
#  - Relances automatiques (3 essais / 2s) pour proot-distro et Ubuntu
#  - Surveillance de chaque wget (vérification code retour + fichier non vide)
#    avec relances et blocage immédiat avant installation si échec
#  - Interaction libre sur XFCE4 (langue, fuseau horaire, localisation)
#    + indicateur d'activité périodique pour éviter l'impression de blocage
#  - Configuration Termux-X11, lanceur ~/.shortcuts/Ubuntu.sh & alias
#######################################################################

# ============== CONFIGURATION ==============
TOTAL_STEPS=10
CURRENT_STEP=0
MAX_RETRIES=3
RETRY_DELAY=2

# Options dpkg pour privilégier automatiquement la version du mainteneur
DPKG_CONF_NEW=(
    -o Dpkg::Options::="--force-confdef"
    -o Dpkg::Options::="--force-confnew"
)

# ============== COULEURS ==============
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
NC='\033[0m'
BOLD='\033[1m'

# ============== FONCTIONS UTILITAIRES ==============
update_progress() {
    CURRENT_STEP=$((CURRENT_STEP + 1))
    PERCENT=$((CURRENT_STEP * 100 / TOTAL_STEPS))

    FILLED=$((PERCENT / 5))
    EMPTY=$((20 - FILLED))

    BAR="${GREEN}"
    for ((i = 0; i < FILLED; i++)); do BAR+="█"; done
    BAR+="${GRAY}"
    for ((i = 0; i < EMPTY; i++)); do BAR+="░"; done
    BAR+="${NC}"

    echo ""
    echo -e "${WHITE}============================================================${NC}"
    echo -e "${CYAN}  PROGRESSION : ${WHITE}Étape ${CURRENT_STEP}/${TOTAL_STEPS}${NC}  ${BAR}  ${WHITE}${PERCENT}%${NC}"
    echo -e "${WHITE}============================================================${NC}"
    echo ""
}

abort_install() {
    local reason="$1"
    echo ""
    echo -e "${RED}============================================================${NC}"
    echo -e "${RED}  ERREUR CRITIQUE — INSTALLATION INTERROMPUE${NC}"
    echo -e "${RED}============================================================${NC}"
    echo -e "${YELLOW}  $reason${NC}"
    echo -e "${GRAY}  L'installation n'est pas possible ou a échoué sur cet appareil.${NC}"
    echo ""
    exit 1
}

# ============== BANNIÈRE ==============
show_banner() {
    clear
    echo -e "${CYAN}"
    cat << 'BANNER'
    +----------------------------------------------+
    |                                              |
    |    TERMUX UBUNTU + XFCE4 + SYDONIA SETUP     |
    |                                              |
    |                         PAR SIDATE KEITA     |
    |                                              |
    +----------------------------------------------+
BANNER
    echo -e "${NC}"
    echo -e "${WHITE}  Environnement Ubuntu (PRoot) + Bureau XFCE4 + OpenWebStart + SYDONIA${NC}"
    echo ""
}

# ============== ÉTAPE 1 : MISE À JOUR TERMUX ==============
step_termux_update() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Mise à jour des paquets Termux...${NC}"
    echo -e "${GRAY}  (Version du mainteneur sélectionnée automatiquement en cas de conflit de conf)${NC}"
    echo ""

    pkg update -y
    pkg upgrade -y "${DPKG_CONF_NEW[@]}" < /dev/tty
    echo -e "  ${GREEN}[OK]${NC} Paquets Termux mis à jour."
}

# ============== ÉTAPE 2 : DÉPÔT X11-REPO ==============
step_x11_repo() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Installation de x11-repo...${NC}"
    echo ""

    pkg install x11-repo -y "${DPKG_CONF_NEW[@]}" < /dev/tty
    echo -e "  ${GREEN}[OK]${NC} Dépôt x11-repo installé."
}

# ============== ÉTAPE 3 : PROOT-DISTRO (3 ESSAIS / 2S) ==============
step_proot_distro() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Installation de proot-distro...${NC}"
    echo ""

    local attempt=1
    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        echo -e "  ${YELLOW}[Essai ${attempt}/${MAX_RETRIES}]${NC} Installation de proot-distro..."
        if pkg install proot-distro -y "${DPKG_CONF_NEW[@]}" < /dev/tty; then
            echo -e "  ${GREEN}[OK]${NC} proot-distro installé avec succès."
            return 0
        fi

        if [ "$attempt" -lt "$MAX_RETRIES" ]; then
            echo -e "  ${YELLOW}[!] Échec de l'essai ${attempt}. Nouvelle tentative dans ${RETRY_DELAY}s...${NC}"
            sleep "$RETRY_DELAY"
        fi
        attempt=$((attempt + 1))
    done

    abort_install "Impossible d'installer 'proot-distro' après ${MAX_RETRIES} tentatives."
}

# ============== ÉTAPE 4 : INSTALLATION UBUNTU (NON INTERACTIVE, 3 ESSAIS / 2S) ==============
step_install_ubuntu() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Installation d'Ubuntu dans proot-distro...${NC}"
    echo ""

    local attempt=1
    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        echo -e "  ${YELLOW}[Essai ${attempt}/${MAX_RETRIES}]${NC} Téléchargement et installation d'Ubuntu..."
        if proot-distro install ubuntu; then
            echo -e "  ${GREEN}[OK]${NC} Ubuntu installé avec succès."
            return 0
        fi

        if [ "$attempt" -lt "$MAX_RETRIES" ]; then
            echo -e "  ${YELLOW}[!] Échec de l'essai ${attempt}. Nouvelle tentative dans ${RETRY_DELAY}s...${NC}"
            sleep "$RETRY_DELAY"
        fi
        attempt=$((attempt + 1))
    done

    abort_install "Impossible d'installer Ubuntu via proot-distro après ${MAX_RETRIES} tentatives."
}

# ============== ÉTAPE 5 : CONFIGURATION D'UBUNTU & XFCE4 ==============
step_setup_ubuntu() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Mise à jour d'Ubuntu et installation d'XFCE4...${NC}"
    echo ""

    proot-distro login ubuntu -- bash -c '
        set -e
        DPKG_OPTS=(-o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confnew")

        apt update
        apt upgrade -y "${DPKG_OPTS[@]}"

        echo ""
        echo ">>> Installation de XFCE4 et des outils associés..."
        echo ">>> Veuillez répondre aux questions de configuration (langue, fuseau horaire, etc.) si elles s'\''affichent."
        echo ">>> ATTENTION : Cette étape est longue. Vers 50-51%, l'\''affichage peut"
        echo ">>> sembler figé pendant la configuration des paquets : patientez sans quitter."
        echo ""

        # Animation périodique non bloquante pendant que apt tourne au premier plan
        (
            frames=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
            tick=0
            while true; do
                sleep 5
                f="${frames[$((tick % ${#frames[@]}))]}"
                echo "  [$f] Installation XFCE4 en cours... Termux est actif, veuillez patienter."
                tick=$((tick + 1))
            done
        ) &
        PULSE_PID=$!

        # Arrêt propre de l'\''animation à la sortie (succès ou erreur)
        trap "kill $PULSE_PID 2>/dev/null || true; wait $PULSE_PID 2>/dev/null || true" EXIT

        apt install -y xfce4 xfce4-goodies thunar-archive-plugin xterm dbus-x11

        kill "$PULSE_PID" 2>/dev/null || true
        wait "$PULSE_PID" 2>/dev/null || true
        trap - EXIT

        apt install -y "${DPKG_OPTS[@]}" wget atril
    ' < /dev/tty

    echo -e "  ${GREEN}[OK]${NC} Environnement graphique et outils de base installés dans Ubuntu."
}

# ============== ÉTAPE 6 : JAVA, OPENWEBSTART & SYDONIA (WGET SURVEILLÉ) ==============
step_sydonia_and_java() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Téléchargement & installation d'OpenWebStart, Java 11, Liberica JRE 8 & SYDONIA...${NC}"
    echo ""

    if ! proot-distro login ubuntu -- bash -c '
        set -e
        DPKG_OPTS=(-o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confnew")
        MAX_RETRIES=3
        RETRY_DELAY=2

        # Fonction de téléchargement surveillé avec relances et contrôle de fichier
        download_with_retry() {
            local label="$1"
            local out_file="$2"
            local url="$3"
            local use_ua="${4:-no}"
            local attempt=1

            while [ "$attempt" -le "$MAX_RETRIES" ]; do
                echo "  [Essai ${attempt}/${MAX_RETRIES}] Téléchargement de ${label}..."
                rm -f "$out_file"

                if [ "$use_ua" = "yes" ]; then
                    if wget -U "Mozilla/5.0 (Windows NT 10.0; Win64; x64)" -O "$out_file" "$url" && [ -s "$out_file" ]; then
                        echo "  [OK] ${label} téléchargé avec succès."
                        return 0
                    fi
                else
                    if wget -O "$out_file" "$url" && [ -s "$out_file" ]; then
                        echo "  [OK] ${label} téléchargé avec succès."
                        return 0
                    fi
                fi

                rm -f "$out_file"
                if [ "$attempt" -lt "$MAX_RETRIES" ]; then
                    echo "  [!] Échec du téléchargement de ${label} (essai ${attempt}). Nouvelle tentative dans ${RETRY_DELAY}s..."
                    sleep "$RETRY_DELAY"
                fi
                attempt=$((attempt + 1))
            done

            echo "  [ERREUR] Échec définitif du téléchargement de ${label} après ${MAX_RETRIES} tentatives."
            return 1
        }

        cd ~
        download_with_retry \
            "OpenWebStart 1.14.1" \
            "$HOME/OpenWebStart_linux_1_14_1.deb" \
            "https://github.com/karakun/OpenWebStart/releases/download/v1.14.1/OpenWebStart_linux_1_14_1.deb" \
            "no"

        apt install -y "${DPKG_OPTS[@]}" ./OpenWebStart_linux_1_14_1.deb
        apt install -y "${DPKG_OPTS[@]}" openjdk-11-jre

        echo "--- Vérification de javaws ---"
        javaws -version || true

        mkdir -p ~/Downloads/java
        cd ~/Downloads
        download_with_retry \
            "BellSoft Liberica JRE 8u412" \
            "$HOME/Downloads/bellsoft-jre8u412-linux-aarch64.tar.gz" \
            "https://github.com/bell-sw/Liberica/releases/download/8u412+9/bellsoft-jre8u412+9-linux-aarch64.tar.gz" \
            "no"

        tar -xzf bellsoft-jre8u412-linux-aarch64.tar.gz -C java/

        mkdir -p ~/Desktop
        cd ~/Desktop
        download_with_retry \
            "SYDONIA.jnlp" \
            "$HOME/Desktop/SYDONIA.jnlp" \
            "http://sydonia.douanes.ml/ASYCUDAWorldInternetProductionBig.jnlp" \
            "yes"
    ' < /dev/tty; then
        abort_install "Un téléchargement requis (OpenWebStart, Liberica JRE 8 ou SYDONIA.jnlp) a échoué. L'installation a été stoppée avant d'installer un paquet incomplet."
    fi

    echo -e "  ${GREEN}[OK]${NC} OpenWebStart, Java 11, Liberica JRE 8 et SYDONIA.jnlp configurés."
}

# ============== ÉTAPE 7 : X11 & START-DESKTOP DANS UBUNTU ==============
step_ubuntu_x11_script() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Configuration X11 et création de /usr/local/bin/start-desktop...${NC}"
    echo ""

    proot-distro login ubuntu -- bash -c '
        set -e
        DPKG_OPTS=(-o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confnew")

        mkdir -p /data/data/com.termux/files/usr/tmp
        rm -rf /tmp/.X11-unix
        ln -s /data/data/com.termux/files/usr/tmp/.X11-unix /tmp/.X11-unix

        apt update && apt install -y inotify-tools atril "${DPKG_OPTS[@]}"

        cat << '\''EOF'\'' > /usr/local/bin/surveiller_pdf_tmp.sh
#!/usr/bin/env bash
set -euo pipefail
export DISPLAY="${DISPLAY:-:1}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/data/data/com.termux/files/usr/tmp}"
CACHE="/tmp/.dernier_pdf_ouvert"
inotifywait -m -e close_write -e moved_to --format '\''%w%f'\'' /tmp/ | while IFS= read -r FILE; do
if [[ -f "$FILE" ]] && [[ "${FILE,,}" == *.pdf ]]; then
sleep 0.5
REAL="$(realpath "$FILE")" || continue
if [[ "$(cat "$CACHE" 2>/dev/null || true)" != "$REAL" ]]; then
printf '\''%s'\'' "$REAL" > "$CACHE"
atril "$REAL" >/dev/null 2>&1 &
fi
fi
done
EOF
        chmod +x /usr/local/bin/surveiller_pdf_tmp.sh

        cat << '\''EOF'\'' > /usr/local/bin/start-desktop
#!/bin/bash
export DISPLAY=:1
export XDG_RUNTIME_DIR=/data/data/com.termux/files/usr/tmp
export PULSE_SERVER=127.0.0.1

pgrep -f "[/]usr/local/bin/surveiller_pdf_tmp.sh" >/dev/null || \
  nohup /usr/local/bin/surveiller_pdf_tmp.sh >/tmp/surveiller_pdf.log 2>&1 &

dbus-launch --exit-with-session startxfce4
EOF

        chmod +x /usr/local/bin/start-desktop
    ' < /dev/tty

    echo -e "  ${GREEN}[OK]${NC} Lien X11 et /usr/local/bin/start-desktop prêts."
}
# ============== ÉTAPE 8 : TERMUX-X11 NIGHTLY ==============
step_termux_x11() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Installation de termux-x11-nightly...${NC}"
    echo ""

    pkg install termux-x11-nightly -y "${DPKG_CONF_NEW[@]}" < /dev/tty
    echo -e "  ${GREEN}[OK]${NC} termux-x11-nightly installé."
}

# ============== ÉTAPE 9 : SCRIPT SHORTCUTS UBUNTU.SH ==============
step_shortcuts_script() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Création de ~/.shortcuts/Ubuntu.sh...${NC}"
    echo ""

    mkdir -p ~/.shortcuts

    cat << 'EOF' > ~/.shortcuts/Ubuntu.sh
termux-x11 :1 -legacy-drawing &
sleep 1.5
am start -n com.termux.x11/com.termux.x11.MainActivity
proot-distro login ubuntu --shared-tmp -- start-desktop
EOF

    chmod +x ~/.shortcuts/Ubuntu.sh
    echo -e "  ${GREEN}[OK]${NC} Script ~/.shortcuts/Ubuntu.sh créé et exécutable."
}

# ============== ÉTAPE 10 : ALIAS DANS ~/.BASHRC ==============
step_bashrc_alias() {
    update_progress
    echo -e "${PURPLE}[Étape ${CURRENT_STEP}/${TOTAL_STEPS}] Ajout automatique de l'alias 'ubuntu' dans ~/.bashrc...${NC}"
    echo ""

    local alias_line='alias ubuntu="~/.shortcuts/Ubuntu.sh"'

    touch ~/.bashrc
    if ! grep -qxF "$alias_line" ~/.bashrc 2>/dev/null; then
        echo "$alias_line" >> ~/.bashrc
        echo -e "  ${GREEN}[OK]${NC} Alias ajouté dans ~/.bashrc."
    else
        echo -e "  ${CYAN}[i]${NC} L'alias est déjà présent dans ~/.bashrc."
    fi
}

# ============== RÉCAPITULATIF FINAL ==============
show_completion() {
    echo ""
    echo -e "${GREEN}"
    cat << 'COMPLETE'
    +--------------------------------------------------+
    |                                                  |
    |      INSTALLATION TERMINEE AVEC SUCCES !         |
    |                                                  |
    |               100% - Tout est prêt               |
    |                                                  |
    +--------------------------------------------------+
COMPLETE
    echo -e "${NC}"

    echo -e "${WHITE}  Tout s'est bien déroulé !${NC}"
    echo ""
    echo -e "${YELLOW}============================================================${NC}"
    echo -e "${WHITE}  Pour activer l'alias immédiatement dans ce terminal :${NC}"
    echo -e "     ${GREEN}source ~/.bashrc${NC}"
    echo ""
    echo -e "${WHITE}  Pour lancer ton environnement graphique :${NC}"
    echo -e "     ${GREEN}ubuntu${NC}   ${GRAY}(ou via le widget/raccourci ~/.shortcuts/Ubuntu.sh)${NC}"
    echo -e "${YELLOW}============================================================${NC}"
    echo ""
}

# ============== PROGRAMME PRINCIPAL ==============
main() {
    show_banner

    echo -e "${WHITE}  Ce script conçu et maintenu par Sidate KEITA, installe automatiquement :${NC}"
    echo -e "${CYAN}   - proot-distro & Ubuntu${NC}"
    echo -e "${CYAN}   - Bureau XFCE4, xterm, dbus-x11, atril${NC}"
    echo -e "${CYAN}   - OpenWebStart 1.14.1, Java 11, Liberica JRE 8 & SYDONIA.jnlp${NC}"
    echo -e "${CYAN}   - termux-x11-nightly, lanceur ~/.shortcuts/Ubuntu.sh & alias 'ubuntu'${NC}"
    echo ""
    echo -e "${GRAY}  Durée estimée : 15 à 30 minutes selon la connexion et l'appareil.${NC}"
    echo -e "${YELLOW}  Certaines étapes peuvent demander un choix manuel (langue / fuseau horaire).${NC}"
    echo ""
    echo -e "${WHITE}  Appuie sur [Entrée] pour démarrer ou [Ctrl+C] pour annuler...${NC}"
    read -r < /dev/tty

    step_termux_update
    step_x11_repo
    step_proot_distro
    step_install_ubuntu
    step_setup_ubuntu
    step_sydonia_and_java
    step_ubuntu_x11_script
    step_termux_x11
    step_shortcuts_script
    step_bashrc_alias

    show_completion
}

main