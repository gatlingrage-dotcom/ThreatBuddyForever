local ADDON_NAME, addonTable = ...

-- Root dictionary to house language maps
addonTable.L = {}
local L = addonTable.L

-- ===========================================================================
-- DEFAULT FALLBACK BASE: ENGLISH (enUS)
-- ===========================================================================
local defaultLocale = {
    LOADED = "ThreatBuddyForever initialized successfully! Type /tbf to configure settings.",
    PANEL_SUB = "Threat Configuration Profile Panel Manager.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "WARN",
    STATUS_OK = "SAFE",
    STATUS_TAUNT = "TAUNT",
    TEXT_GLOW = "Enable Neon Glow Visual Effects",
    TEXT_SOLO = "Hide While Solo (Ignore nameplates when out of groups)",
    TEXT_PET  = "Keep Enabled if Pet is Actively Engaged",
    TEXT_SOUND = "Play Audio Alarm Alerts on Aggro Losses",
    TEXT_HIGHLIGHT = "Scale Target Widget Focus Highlighting",
    TEXT_FILTER = "Filter out Trivial Mobs & Background Totems",
    TEXT_CHARPROFILE = "Use Separate Character Profiles (Ignore Global Settings)",
    TEXT_TANK_TEST = "Tank Test Inversion (act as Tank regardless of spec)",
    TEXT_PLAY = "Play",
    TEXT_LANG = "Language Localization Pack Profile:",
    TEXT_SCALE = "Master Widget Size Scale: ",
    TEXT_TARSCALE = "Focus Target Highlights Scaling: ",
    TEXT_DIST = "Nameplate Horizontal Pixel Spacing Offset: ",
    TEXT_ALPHA = "Threat Indicator Opacity: ",
    TEXT_WISP_ROAM = "Enable roaming Wisp outside combat",
    TEXT_WISP_COMBAT = "Enable Wisps on combat threat indicators",
    TEXT_WISP_PLAYER = "Roaming: visit player frame",
    TEXT_WISP_TARGET = "Roaming: visit target frame",
    TEXT_WISP_ACTIONS = "Roaming: visit action bar",
    TEXT_WISP_ROAM_SIZE = "Roaming Wisp size: ",
    TEXT_WISP_COMBAT_SIZE = "Combat Wisp size: ",
    TEXT_WISP_SPEED = "Roaming speed (pixels/second): ",
    TEXT_WISP_PAUSE = "Roaming stop duration (seconds): ",
    TEXT_VERSION_ALERT = "A newer version (V%s) is available! Please update your addon to prevent script errors.",
}

-- Seed the initial table map
for k, v in pairs(defaultLocale) do L[k] = v end

-- Detect client localization token channel
local gameLocale = GetLocale()

-- Helper proxy function to fetch strings across modular directories safely
function addonTable.GetText(key)
    local forced = ThreatBuddyForeverDB and ThreatBuddyForeverDB.forcedLocale
    local activeLocale = forced or gameLocale
    
    if addonTable.Locales and addonTable.Locales[activeLocale] and addonTable.Locales[activeLocale][key] then
        return addonTable.Locales[activeLocale][key]
    end
    return L[key] or key
end
addonTable.SafeGetText = addonTable.GetText

addonTable.Locales = {}
addonTable.Locales["enUS"] = defaultLocale
-- ===========================================================================
-- PORTUGUÊS (ptBR)
-- ===========================================================================
addonTable.Locales["ptBR"] = {
    LOADED = "ThreatBuddyForever inicializado com sucesso! Digite /tbf para configurar as opções.",
    PANEL_SUB = "Gerenciador de Perfis de Configuração de Ameaça.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "ALERTA",
    STATUS_OK = "SEGURO",
    STATUS_TAUNT = "PROVOCADO",
    TEXT_GLOW = "Ativar Efeitos Visuais de Brilho Neon",
    TEXT_SOLO = "Ocultar Jogando Solo (Ignorar placas fora de grupo)",
    TEXT_PET  = "Manter Ativo se o Ajudante Estiver Engajado",
    TEXT_SOUND = "Tocar Alarme Sonoro ao Perder o Agro",
    TEXT_HIGHLIGHT = "Aumentar Escala do Alvo em Foco",
    TEXT_FILTER = "Filtrar Criaturas Triviais e Totens de Fundo",
    TEXT_CHARPROFILE = "Usar Perfis de Personagem Separados (Ignorar Configurações Globais)",
    TEXT_TANK_TEST = "Inversão de teste de tank (agir como tank em qualquer spec)",
    TEXT_PLAY = "Tocar",
    TEXT_LANG = "Perfil de Idioma da Localização:",
    TEXT_SCALE = "Escala de Tamanho do Widget Geral: ",
    TEXT_TARSCALE = "Escala de Realce do Alvo Focado: ",
    TEXT_DIST = "Deslocamento Pixel Horizontal das Placas: ",
    TEXT_ALPHA = "Opacidade do Indicador de Ameaça: ",
    TEXT_WISP_ROAM = "Ativar Wisp errante fora de combate",
    TEXT_WISP_COMBAT = "Ativar Wisps nos indicadores de ameaça em combate",
    TEXT_WISP_PLAYER = "Errante: visitar quadro do jogador",
    TEXT_WISP_TARGET = "Errante: visitar quadro do alvo",
    TEXT_WISP_ACTIONS = "Errante: visitar barra de ação",
    TEXT_WISP_ROAM_SIZE = "Tamanho do Wisp errante: ",
    TEXT_WISP_COMBAT_SIZE = "Tamanho do Wisp em combate: ",
    TEXT_WISP_SPEED = "Velocidade errante (pixels/segundo): ",
    TEXT_WISP_PAUSE = "Duração da parada errante (segundos): ",
    TEXT_VERSION_ALERT = "Uma nova versão (V%s) está disponível! Por favor, atualize o addon para evitar erros de script.",
}
-- ===========================================================================
-- ESPAÑOL (esES / esMX)
-- ===========================================================================
local esLocale = {
    LOADED = "¡ThreatBuddyForever inicializado correctamente! Escribe /tbf para configurar las opciones.",
    PANEL_SUB = "Gestor del Panel de Configuración de Amenaza.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "AVISO",
    STATUS_OK = "SEGURO",
    STATUS_TAUNT = "PROVOCADO",
    TEXT_GLOW = "Activar Efectos Visuales de Brillo Neón",
    TEXT_SOLO = "Ocultar al Jugar Solo (Ignorar placas fuera de grupo)",
    TEXT_PET  = "Mantener Activo si la Mascota Está en Combate",
    TEXT_SOUND = "Reproducir Alarma Sonora al Perder el Agro",
    TEXT_HIGHLIGHT = "Escalar Resaltado del Objetivo en Foco",
    TEXT_FILTER = "Filtrar Criaturas Triviales y Tótems de Fondo",
    TEXT_CHARPROFILE = "Usar Perfiles de Personaje Separados (Ignorar Ajustes Globales)",
    TEXT_TANK_TEST = "Inversión de prueba de tanque (actuar como tanque con cualquier spec)",
    TEXT_PLAY = "Reproducir",
    TEXT_LANG = "Perfil de Idioma de Localización:",
    TEXT_SCALE = "Escala de Tamaño del Widget Principal: ",
    TEXT_TARSCALE = "Escala de Resaltado del Objetivo: ",
    TEXT_DIST = "Desplazamiento Pixel Horizontal de Placas: ",
    TEXT_ALPHA = "Opacidad del Indicador de Amenaza: ",
    TEXT_WISP_ROAM = "Activar Wisp errante fuera de combate",
    TEXT_WISP_COMBAT = "Activar Wisps en los indicadores de amenaza en combate",
    TEXT_WISP_PLAYER = "Errante: visitar marco del jugador",
    TEXT_WISP_TARGET = "Errante: visitar marco del objetivo",
    TEXT_WISP_ACTIONS = "Errante: visitar barra de acción",
    TEXT_WISP_ROAM_SIZE = "Tamaño del Wisp errante: ",
    TEXT_WISP_COMBAT_SIZE = "Tamaño del Wisp en combate: ",
    TEXT_WISP_SPEED = "Velocidad errante (píxeles/segundo): ",
    TEXT_WISP_PAUSE = "Duración de la parada errante (segundos): ",
    TEXT_VERSION_ALERT = "¡Una nueva versión (V%s) está disponible! Por favor, actualiza el addon para evitar errores de script.",
}
addonTable.Locales["esES"] = esLocale
addonTable.Locales["esMX"] = esLocale
-- ===========================================================================
-- ITALIANO (itIT)
-- ===========================================================================
addonTable.Locales["itIT"] = {
    LOADED = "ThreatBuddyForever inizializzato con successo! Digita /tbf para configurare le opzioni.",
    PANEL_SUB = "Gestore del Pannello di Configurazione della Minaccia.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "OCCHIO",
    STATUS_OK = "SICURO",
    STATUS_TAUNT = "PROVOCATO",
    TEXT_GLOW = "Attiva Effetti Visivi di Bagliore al Neon",
    TEXT_SOLO = "Nascondi Quando Sei Solo (Ignora piastre fuori dal gruppo)",
    TEXT_PET  = "Mantieni Attivo se il Famiglio è in Combattimento",
    TEXT_SOUND = "Riproduci Allarme Sonoro alla Perdita di Aggro",
    TEXT_HIGHLIGHT = "Scala l'Evidenziazione del Bersaglio in Focus",
    TEXT_FILTER = "Filtra Mostri Triviali e Totem di Sfondo",
    TEXT_CHARPROFILE = "Usa Profili Personaggio Separati (Ignore Impostazioni Globali)",
    TEXT_TANK_TEST = "Inversione test tank (agisci da tank con qualsiasi spec)",
    TEXT_PLAY = "Riproduci",
    TEXT_LANG = "Profilo della Lingua di Localizzazione:",
    TEXT_SCALE = "Scala Dimensioni del Widget Principale: ",
    TEXT_TARSCALE = "Scala di Evidenziazione del Bersaglio: ",
    TEXT_DIST = "Distanza Pixel Orizzontale delle Piastre: ",
    TEXT_ALPHA = "Opacità dell'Indicatore di Minaccia: ",
    TEXT_WISP_ROAM = "Attiva Wisp vagante fuori dal combattimento",
    TEXT_WISP_COMBAT = "Attiva Wisp sugli indicatori di minaccia in combattimento",
    TEXT_WISP_PLAYER = "Vagante: visita il riquadro del giocatore",
    TEXT_WISP_TARGET = "Vagante: visita il riquadro del bersaglio",
    TEXT_WISP_ACTIONS = "Vagante: visita la barra delle azioni",
    TEXT_WISP_ROAM_SIZE = "Dimensione Wisp vagante: ",
    TEXT_WISP_COMBAT_SIZE = "Dimensione Wisp in combattimento: ",
    TEXT_WISP_SPEED = "Velocità vagante (pixel/secondo): ",
    TEXT_WISP_PAUSE = "Durata della sosta vagante (secondi): ",
    TEXT_VERSION_ALERT = "È disponibile una nuova versione (V%s)! Aggiorna l'addon per evitare errori di script.",
}
-- ===========================================================================
-- FRANÇAIS (frFR)
-- ===========================================================================
addonTable.Locales["frFR"] = {
    LOADED = "ThreatBuddyForever initialisé avec succès ! Tapez /tbf pour configurer les options.",
    PANEL_SUB = "Gestionnaire du Panneau de Configuration de la Menace.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "ATTEN",
    STATUS_OK = "SÉCUR",
    STATUS_TAUNT = "PROVOQUÉ",
    TEXT_GLOW = "Activer les Effets Visuels de Lueur Néon",
    TEXT_SOLO = "Masquer en Solo (Ignorer les plaques hors groupe)",
    TEXT_PET  = "Maintenir Actif si le Familier est Engagé",
    TEXT_SOUND = "Jouer une Alarme Sonore en Cas de Perte d'Aggro",
    TEXT_HIGHLIGHT = "Mettre à l'Échelle le Ciblage Prioritaire",
    TEXT_FILTER = "Filtrer les Créatures Triviales & Totems de Fond",
    TEXT_CHARPROFILE = "Utiliser des Profils de Personnage Séparés",
    TEXT_TANK_TEST = "Inversion test tank (agir en tank quelle que soit la spé)",
    TEXT_PLAY = "Jouer",
    TEXT_LANG = "Profil de Langue de Localisation :",
    TEXT_SCALE = "Échelle de Taille du Widget Principal : ",
    TEXT_TARSCALE = "Échelle de Mise en Valeur de la Cible : ",
    TEXT_DIST = "Décalage Pixel Horizontal des Plaques : ",
    TEXT_ALPHA = "Opacité de l'Indicateur de Menace: ",
    TEXT_WISP_ROAM = "Activer le Wisp errant hors combat",
    TEXT_WISP_COMBAT = "Activer les Wisps sur les indicateurs de menace en combat",
    TEXT_WISP_PLAYER = "Errant : visiter le cadre du joueur",
    TEXT_WISP_TARGET = "Errant : visiter le cadre de la cible",
    TEXT_WISP_ACTIONS = "Errant : visiter la barre d'action",
    TEXT_WISP_ROAM_SIZE = "Taille du Wisp errant : ",
    TEXT_WISP_COMBAT_SIZE = "Taille du Wisp en combat : ",
    TEXT_WISP_SPEED = "Vitesse d'errance (pixels/seconde) : ",
    TEXT_WISP_PAUSE = "Durée de l'arrêt errant (secondes) : ",
    TEXT_VERSION_ALERT = "Une nouvelle version (V%s) est disponible ! Veuillez mettre à jour l'addon pour éviter des erreurs.",
}
-- ===========================================================================
-- DEUTSCH (deDE)
-- ===========================================================================
addonTable.Locales["deDE"] = {
    LOADED = "ThreatBuddyForever erfolgreich initialisiert! Gib /tbf ein, um die Optionen zu konfigurieren.",
    PANEL_SUB = "Bedrohungskonfigurations-Profilmanager.",
    STATUS_AGRO = "AGRO",
    STATUS_WARN = "WARNUNG",
    STATUS_OK = "SICHER",
    STATUS_TAUNT = "SPOTT",
    TEXT_GLOW = "Neon-Leuchteffekte aktivieren",
    TEXT_SOLO = "Solo ausblenden (Namensplaketten außerhalb von Gruppen ignorieren)",
    TEXT_PET  = "Aktiv lassen, wenn das Begleiter aktiv kämpft",
    TEXT_SOUND = "Akustischen Alarm bei Aggro-Verlust abspielen",
    TEXT_HIGHLIGHT = "Hervorhebung des Fokusziels skalieren",
    TEXT_FILTER = "Triviale Mobs & Hintergrund-Totems filtern",
    TEXT_CHARPROFILE = "Separate Charakterprofile verwenden (Globale Einstellungen ignorieren)",
    TEXT_TANK_TEST = "Tank-Test-Umkehr (als Tank agieren, egal welche Spezialisierung)",
    TEXT_PLAY = "Abspielen",
    TEXT_LANG = "Sprachlokalisierungspaket-Profil:",
    TEXT_SCALE = "Haupt-Widget-Größenskalierung: ",
    TEXT_TARSCALE = "Hervorhebungsskalierung des Fokusziels: ",
    TEXT_DIST = "Horizontaler Pixelabstand der Namensplaketten: ",
    TEXT_ALPHA = "Bedrohungsanzeige-Deckkraft: ",
    TEXT_WISP_ROAM = "Umherstreifendes Wisp außerhalb des Kampfes aktivieren",
    TEXT_WISP_COMBAT = "Wisps an Bedrohungsanzeigen im Kampf aktivieren",
    TEXT_WISP_PLAYER = "Umherstreifen: Spielerrahmen besuchen",
    TEXT_WISP_TARGET = "Umherstreifen: Zielrahmen besuchen",
    TEXT_WISP_ACTIONS = "Umherstreifen: Aktionsleiste besuchen",
    TEXT_WISP_ROAM_SIZE = "Größe des umherstreifenden Wisps: ",
    TEXT_WISP_COMBAT_SIZE = "Größe des Kampf-Wisps: ",
    TEXT_WISP_SPEED = "Streifgeschwindigkeit (Pixel/Sekunde): ",
    TEXT_WISP_PAUSE = "Dauer der Streifpause (Sekunden): ",
    TEXT_VERSION_ALERT = "Eine neuere Version (V%s) ist verfügbar! Bitte aktualisiere das Addon, um Skriptfehler zu vermeiden.",
}
-- ===========================================================================
-- 日本語 (jaJP)
-- ===========================================================================
addonTable.Locales["jaJP"] = {
    LOADED = "ThreatBuddyForever が正常に初期化されました！設定するには /tbf と入力してください。",
    PANEL_SUB = "脅威設定プロファイルパネルマネージャー。",
    STATUS_AGRO = "ヘイト",
    STATUS_WARN = "警告",
    STATUS_OK = "安全",
    STATUS_TAUNT = "挑発中",
    TEXT_GLOW = "ネオングロー視覚効果を有効にする",
    TEXT_SOLO = "ソロ時は非表示（グループ外 of ネームプレートを無視）",
    TEXT_PET  = "ペットが戦闘中の場合は有効を維持",
    TEXT_SOUND = "タゲ落ち時に警告音を再生",
    TEXT_HIGHLIGHT = "ターゲットウィジェットの拡大強調表示",
    TEXT_FILTER = "雑魚Mobや背景のトーテムを除外",
    TEXT_CHARPROFILE = "キャラクターごとのプロファイルを使用（全体設定を無視）",
    TEXT_TANK_TEST = "タンクテスト反転(専門分野に関係なくタンクとして動作)",
    TEXT_PLAY = "再生",
    TEXT_LANG = "言語ロケールパック設定：",
    TEXT_SCALE = "マスターウィジェットのサイズ倍率：",
    TEXT_TARSCALE = "ターゲット強調表示の拡大倍率：",
    TEXT_DIST = "ネームプレートの水平ピクセルオフセット：",
    TEXT_ALPHA = "脅威インジケータの不透明度：",
    TEXT_WISP_ROAM = "戦闘外でさまようウィスプを有効にする",
    TEXT_WISP_COMBAT = "戦闘中の脅威インジケータにウィスプを表示する",
    TEXT_WISP_PLAYER = "さまよう：プレイヤーフレームを訪れる",
    TEXT_WISP_TARGET = "さまよう：ターゲットフレームを訪れる",
    TEXT_WISP_ACTIONS = "さまよう：アクションバーを訪れる",
    TEXT_WISP_ROAM_SIZE = "さまようウィスプのサイズ：",
    TEXT_WISP_COMBAT_SIZE = "戦闘ウィスプのサイズ：",
    TEXT_WISP_SPEED = "移動速度（ピクセル/秒）：",
    TEXT_WISP_PAUSE = "立ち止まる時間（秒）：",
    TEXT_VERSION_ALERT = "新しいバージョン（V%s）が利用可能です！スクリプトエラーを防ぐためにアドオンを更新してください。",
}
