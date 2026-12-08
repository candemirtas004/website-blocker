import Foundation

public enum Language: String, CaseIterable, Codable, Sendable {
    case en, tr, de, es, fr, pt, it, ru

    public var nativeName: String {
        switch self {
        case .en: return "English"
        case .tr: return "Türkçe"
        case .de: return "Deutsch"
        case .es: return "Español"
        case .fr: return "Français"
        case .pt: return "Português"
        case .it: return "Italiano"
        case .ru: return "Русский"
        }
    }

    /// Matches "tr", "TR", "Türkçe", "turkish"-style input loosely by code or native name.
    public init?(loose input: String) {
        let s = input.trimmingCharacters(in: .whitespaces).lowercased()
        if let l = Language(rawValue: s) { self = l; return }
        if let l = Language.allCases.first(where: { $0.nativeName.lowercased() == s }) { self = l; return }
        return nil
    }
}

/// Every user-facing string. English is the source; other languages fall back to it.
public enum Key: String, CaseIterable, Sendable {
    case errorPrefix, sudoFailed, saveFailed, hostsWriteFailed, pasteDetected
    case help
    case invalidPreset, invalidSite, addUsage, allAlready, added, listEmpty
    case serviceInstalled, serviceNotInstalled, blockedCount, pausedStatus, blockingOn
    case pendingRequest, pendingWait, pendingReady, pendingExpired
    case alreadyPending, requestLabel, reasonPrompt, reasonTooShort, requestOpened
    case pauseRange, removeUsage, notOnList, noPending, cancelled
    case tooEarly, expiredRestart, yourReason, typeChallenge, aborted
    case uninstalled, pausedDone, removedDone, wrongText
    case installFailed, serviceStartFailed, installed, daemonRoot
    case actionPause, actionRemove, actionUninstall
    case chooseLanguage, languageSet, invalidLanguage
    case presetSocial, presetVideo, presetNews, presetForums
    case countdown, cooldownDone, minutesLeft, helpHint
}

public struct Localizer: Sendable {
    public let language: Language

    public init(_ language: Language) { self.language = language }

    public func callAsFunction(_ key: Key, _ args: CVarArg...) -> String {
        let template = Strings.table[language]?[key] ?? Strings.table[.en]![key]!
        return args.isEmpty ? template : String(format: template, arguments: args)
    }
}

enum Strings {
    static let table: [Language: [Key: String]] = [
        .en: en, .tr: tr, .de: de, .es: es, .fr: fr, .pt: pt, .it: it, .ru: ru,
    ]

    // Help placeholders: %1$d = cooldown minutes, %2$d = max pause minutes.

    static let en: [Key: String] = [
        .errorPrefix: "error: ",
        .sudoFailed: "could not run sudo",
        .saveFailed: "could not save state: %@",
        .hostsWriteFailed: "could not write the hosts file: %@",
        .pasteDetected: "Paste detected. You have to type it by hand.",
        .help: """
        blocker: a website blocker that starts at boot and is hard to turn off

        Setup
          blocker install              Install the service and start it at boot
          blocker language [code]      Change the language
        Sites
          blocker add <site> ...       Add sites (instant)
          blocker add --preset <name>  Add a preset group (see blocker presets)
          blocker list                 Blocked sites
          blocker presets              Preset groups
          blocker status               Status
        Hard steps (write a reason, wait %1$d min, type a long text by hand)
          blocker pause [min]          Pause temporarily (max %2$d min)
          blocker remove <site>        Remove a site from the list
          blocker uninstall            Remove everything
          blocker confirm              Confirm the pending request
          blocker wait                 Show the countdown again
          blocker cancel               Cancel the pending request
        """,
        .invalidPreset: "invalid preset. Options: %@",
        .invalidSite: "invalid site: %@",
        .addUsage: "name a site: blocker add youtube.com",
        .allAlready: "All of them are already on the list.",
        .added: "Added: %@",
        .listEmpty: "The list is empty. Add one: blocker add youtube.com",
        .serviceInstalled: "Service: installed",
        .serviceNotInstalled: "Service: not installed (blocker install)",
        .blockedCount: "Blocked sites: %d",
        .pausedStatus: "PAUSED, blocking returns in %@",
        .blockingOn: "Blocking: on",
        .pendingRequest: "Pending request: %@",
        .pendingWait: "  Wait %@ more before you can confirm",
        .pendingReady: "  Ready to confirm: blocker confirm (within %@)",
        .pendingExpired: "  Expired",
        .alreadyPending: "there is already a pending request (%@). See blocker status / blocker cancel",
        .requestLabel: "Request: %@",
        .reasonPrompt: "Do you really need this? Write down why you are doing it (at least %d characters):",
        .reasonTooShort: "reason too short, no request was opened",
        .requestOpened: """

        OK. Run `blocker confirm` in %1$d min.
        If you don't confirm within %2$d min after that, the request is dropped.
        Changed your mind? blocker cancel
        """,
        .pauseRange: "duration must be between 1 and %d min",
        .removeUsage: "name a site: blocker remove youtube.com",
        .notOnList: "%@ is not on the list",
        .noPending: "No pending request.",
        .cancelled: "Request cancelled. Good call.",
        .tooEarly: "too early, wait %@ more",
        .expiredRestart: "the request expired, you have to start over",
        .yourReason: "Your reason: \"%@\"",
        .typeChallenge: "\nTo continue, type the text below by hand. Wrong keys are ignored, spaces and case don't matter, pasting won't work:\n",
        .aborted: "aborted",
        .uninstalled: "The blocker has been removed.",
        .pausedDone: "Paused. Blocking returns in %@.",
        .removedDone: "%@ was removed from the list.",
        .wrongText: "the text didn't match. Try again: blocker confirm",
        .installFailed: "install failed: %@",
        .serviceStartFailed: "could not start the service (launchctl %d)",
        .installed: """
        Installed. The service starts at boot and refreshes the block every %d s.
        Add sites: blocker add youtube.com   or   blocker add --preset social
        """,
        .daemonRoot: "the daemon must run as root",
        .actionPause: "pause for %d min",
        .actionRemove: "remove %@ from the list",
        .actionUninstall: "uninstall the blocker completely",
        .chooseLanguage: "Choose a language (number or code):",
        .languageSet: "Language: %@",
        .invalidLanguage: "unknown language. Options: %@",
        .presetSocial: "Social media",
        .presetVideo: "Video",
        .presetNews: "News",
        .presetForums: "Forums",
        .countdown: "%@ left until you can confirm (Ctrl+C to leave, the request stays open)",
        .cooldownDone: "Time is up! You can confirm now (within %d min).",
        .minutesLeft: "%d min left until you can confirm.",
        .helpHint: "New here? Run `blocker help` to see every command.",
    ]

    static let tr: [Key: String] = [
        .errorPrefix: "hata: ",
        .sudoFailed: "sudo çalıştırılamadı",
        .saveFailed: "durum kaydedilemedi: %@",
        .hostsWriteFailed: "hosts dosyası yazılamadı: %@",
        .pasteDetected: "Yapıştırma algılandı. Elle yazman lazım.",
        .help: """
        blocker: açılışta başlayan, kapatması zor site engelleyici

        Kurulum
          blocker install              Servisi kur ve açılışta başlat
          blocker language [kod]       Dili değiştir
        Siteler
          blocker add <site> ...       Site ekle (anında)
          blocker add --preset <ad>    Hazır grup ekle (blocker presets)
          blocker list                 Engellenen siteler
          blocker presets              Hazır gruplar
          blocker status               Durum
        Zor adımlar (sebep yaz, %1$d dk bekle, uzun metni elle yaz)
          blocker pause [dk]           Geçici duraklat (en fazla %2$d dk)
          blocker remove <site>        Siteyi listeden çıkar
          blocker uninstall            Tamamen kaldır
          blocker confirm              Bekleyen isteği onayla
          blocker wait                 Geri sayımı tekrar göster
          blocker cancel               Bekleyen isteği iptal et
        """,
        .invalidPreset: "geçersiz grup. Seçenekler: %@",
        .invalidSite: "geçersiz site: %@",
        .addUsage: "site belirt: blocker add youtube.com",
        .allAlready: "Hepsi zaten listede.",
        .added: "Eklendi: %@",
        .listEmpty: "Liste boş. Ekle: blocker add youtube.com",
        .serviceInstalled: "Servis: kurulu",
        .serviceNotInstalled: "Servis: kurulu değil (blocker install)",
        .blockedCount: "Engellenen site: %d",
        .pausedStatus: "DURAKLATILDI, %@ sonra geri gelir",
        .blockingOn: "Engelleme: açık",
        .pendingRequest: "Bekleyen istek: %@",
        .pendingWait: "  Onay için %@ daha bekle",
        .pendingReady: "  Onaylanabilir: blocker confirm (%@ içinde)",
        .pendingExpired: "  Süresi doldu",
        .alreadyPending: "zaten bekleyen bir istek var (%@). blocker status / blocker cancel",
        .requestLabel: "İstek: %@",
        .reasonPrompt: "Gerçekten gerekli mi? Bunu neden yapıyorsun, açıkça yaz (en az %d karakter):",
        .reasonTooShort: "sebep çok kısa, istek açılmadı",
        .requestOpened: """

        Tamam. %1$d dk sonra `blocker confirm` çalıştır.
        Sonrasında %2$d dk içinde onaylamazsan istek iptal olur.
        Fikrin değişirse: blocker cancel
        """,
        .pauseRange: "süre 1 ile %d dk arasında olmalı",
        .removeUsage: "site belirt: blocker remove youtube.com",
        .notOnList: "%@ listede yok",
        .noPending: "Bekleyen istek yok.",
        .cancelled: "İstek iptal edildi. İyi karar.",
        .tooEarly: "henüz erken, %@ daha bekle",
        .expiredRestart: "isteğin süresi dolmuş, baştan başlaman lazım",
        .yourReason: "Sebebin: \"%@\"",
        .typeChallenge: "\nDevam etmek için aşağıdaki metni elle yaz. Yanlış tuşlar yok sayılır, boşluk ve büyük/küçük harf önemsiz, yapıştırma çalışmaz:\n",
        .aborted: "vazgeçildi",
        .uninstalled: "Engelleyici kaldırıldı.",
        .pausedDone: "Duraklatıldı. %@ sonra engel geri gelir.",
        .removedDone: "%@ listeden çıkarıldı.",
        .wrongText: "metin eşleşmedi. Tekrar dene: blocker confirm",
        .installFailed: "kurulum başarısız: %@",
        .serviceStartFailed: "servis başlatılamadı (launchctl %d)",
        .installed: """
        Kuruldu. Servis açılışta otomatik başlar ve her %d sn'de engeli tazeler.
        Site ekle: blocker add youtube.com   ya da   blocker add --preset social
        """,
        .daemonRoot: "daemon root olarak çalışmalı",
        .actionPause: "%d dk duraklatma",
        .actionRemove: "%@ sitesini listeden çıkarma",
        .actionUninstall: "engelleyiciyi tamamen kaldırma",
        .chooseLanguage: "Dil seç (numara ya da kod):",
        .languageSet: "Dil: %@",
        .invalidLanguage: "bilinmeyen dil. Seçenekler: %@",
        .presetSocial: "Sosyal medya",
        .presetVideo: "Video",
        .presetNews: "Haber",
        .presetForums: "Forum",
        .countdown: "Onaylamak için %@ kaldı (Ctrl+C ile çıkabilirsin, istek açık kalır)",
        .cooldownDone: "Süre doldu! Artık onaylayabilirsin (%d dk içinde).",
        .minutesLeft: "Onaylamaya %d dk kaldı.",
        .helpHint: "Yeni misin? Bütün komutları görmek için `blocker help` yaz.",
    ]

    static let de: [Key: String] = [
        .errorPrefix: "Fehler: ",
        .sudoFailed: "sudo konnte nicht ausgeführt werden",
        .saveFailed: "Status konnte nicht gespeichert werden: %@",
        .hostsWriteFailed: "Hosts-Datei konnte nicht geschrieben werden: %@",
        .pasteDetected: "Einfügen erkannt. Du musst den Text von Hand tippen.",
        .help: """
        blocker: ein Website-Blocker, der beim Start läuft und schwer abzuschalten ist

        Einrichtung
          blocker install              Dienst installieren und beim Start ausführen
          blocker language [Code]      Sprache ändern
        Websites
          blocker add <Seite> ...      Seiten hinzufügen (sofort)
          blocker add --preset <Name>  Vorlage hinzufügen (siehe blocker presets)
          blocker list                 Gesperrte Seiten
          blocker presets              Vorlagen
          blocker status               Status
        Harte Schritte (Grund schreiben, %1$d Min. warten, langen Text abtippen)
          blocker pause [Min]          Vorübergehend pausieren (max. %2$d Min.)
          blocker remove <Seite>       Seite von der Liste entfernen
          blocker uninstall            Alles entfernen
          blocker confirm              Offene Anfrage bestätigen
          blocker wait                 Countdown erneut anzeigen
          blocker cancel               Offene Anfrage abbrechen
        """,
        .invalidPreset: "ungültige Vorlage. Optionen: %@",
        .invalidSite: "ungültige Seite: %@",
        .addUsage: "Seite angeben: blocker add youtube.com",
        .allAlready: "Alle stehen schon auf der Liste.",
        .added: "Hinzugefügt: %@",
        .listEmpty: "Die Liste ist leer. Hinzufügen: blocker add youtube.com",
        .serviceInstalled: "Dienst: installiert",
        .serviceNotInstalled: "Dienst: nicht installiert (blocker install)",
        .blockedCount: "Gesperrte Seiten: %d",
        .pausedStatus: "PAUSIERT, Sperre kehrt in %@ zurück",
        .blockingOn: "Sperre: an",
        .pendingRequest: "Offene Anfrage: %@",
        .pendingWait: "  Noch %@ warten, bevor du bestätigen kannst",
        .pendingReady: "  Bestätigung möglich: blocker confirm (innerhalb von %@)",
        .pendingExpired: "  Abgelaufen",
        .alreadyPending: "es gibt bereits eine offene Anfrage (%@). Siehe blocker status / blocker cancel",
        .requestLabel: "Anfrage: %@",
        .reasonPrompt: "Brauchst du das wirklich? Schreib auf, warum (mindestens %d Zeichen):",
        .reasonTooShort: "Grund zu kurz, keine Anfrage geöffnet",
        .requestOpened: """

        OK. Führe in %1$d Min. `blocker confirm` aus.
        Wenn du danach nicht innerhalb von %2$d Min. bestätigst, verfällt die Anfrage.
        Meinung geändert? blocker cancel
        """,
        .pauseRange: "Dauer muss zwischen 1 und %d Min. liegen",
        .removeUsage: "Seite angeben: blocker remove youtube.com",
        .notOnList: "%@ steht nicht auf der Liste",
        .noPending: "Keine offene Anfrage.",
        .cancelled: "Anfrage abgebrochen. Gute Entscheidung.",
        .tooEarly: "zu früh, noch %@ warten",
        .expiredRestart: "die Anfrage ist abgelaufen, du musst neu anfangen",
        .yourReason: "Dein Grund: \"%@\"",
        .typeChallenge: "\nUm fortzufahren, tippe den folgenden Text von Hand ab. Falsche Tasten werden ignoriert, Leerzeichen und Groß-/Kleinschreibung sind egal, Einfügen funktioniert nicht:\n",
        .aborted: "abgebrochen",
        .uninstalled: "Der Blocker wurde entfernt.",
        .pausedDone: "Pausiert. Die Sperre kehrt in %@ zurück.",
        .removedDone: "%@ wurde von der Liste entfernt.",
        .wrongText: "der Text stimmt nicht. Nochmal: blocker confirm",
        .installFailed: "Installation fehlgeschlagen: %@",
        .serviceStartFailed: "Dienst konnte nicht gestartet werden (launchctl %d)",
        .installed: """
        Installiert. Der Dienst startet beim Booten und erneuert die Sperre alle %d s.
        Seiten hinzufügen: blocker add youtube.com   oder   blocker add --preset social
        """,
        .daemonRoot: "der Daemon muss als root laufen",
        .actionPause: "%d Min. pausieren",
        .actionRemove: "%@ von der Liste entfernen",
        .actionUninstall: "den Blocker vollständig entfernen",
        .chooseLanguage: "Sprache wählen (Nummer oder Code):",
        .languageSet: "Sprache: %@",
        .invalidLanguage: "unbekannte Sprache. Optionen: %@",
        .presetSocial: "Soziale Medien",
        .presetVideo: "Video",
        .presetNews: "Nachrichten",
        .presetForums: "Foren",
        .countdown: "Noch %@ bis zur Bestätigung (Strg+C zum Verlassen, die Anfrage bleibt offen)",
        .cooldownDone: "Die Zeit ist um! Du kannst jetzt bestätigen (innerhalb von %d Min.).",
        .minutesLeft: "Noch %d Min. bis zur Bestätigung.",
        .helpHint: "Neu hier? Mit `blocker help` siehst du alle Befehle.",
    ]

    static let es: [Key: String] = [
        .errorPrefix: "error: ",
        .sudoFailed: "no se pudo ejecutar sudo",
        .saveFailed: "no se pudo guardar el estado: %@",
        .hostsWriteFailed: "no se pudo escribir el archivo hosts: %@",
        .pasteDetected: "Se detectó un pegado. Tienes que escribirlo a mano.",
        .help: """
        blocker: un bloqueador de sitios que arranca con el equipo y cuesta apagar

        Instalación
          blocker install              Instala el servicio y lo inicia al arrancar
          blocker language [código]    Cambia el idioma
        Sitios
          blocker add <sitio> ...      Añade sitios (al instante)
          blocker add --preset <nombre> Añade un grupo predefinido (blocker presets)
          blocker list                 Sitios bloqueados
          blocker presets              Grupos predefinidos
          blocker status               Estado
        Pasos difíciles (escribe un motivo, espera %1$d min, teclea un texto largo)
          blocker pause [min]          Pausa temporal (máx. %2$d min)
          blocker remove <sitio>       Quita un sitio de la lista
          blocker uninstall            Lo elimina todo
          blocker confirm              Confirma la solicitud pendiente
          blocker wait                 Muestra de nuevo la cuenta atrás
          blocker cancel               Cancela la solicitud pendiente
        """,
        .invalidPreset: "grupo no válido. Opciones: %@",
        .invalidSite: "sitio no válido: %@",
        .addUsage: "indica un sitio: blocker add youtube.com",
        .allAlready: "Todos ya están en la lista.",
        .added: "Añadidos: %@",
        .listEmpty: "La lista está vacía. Añade uno: blocker add youtube.com",
        .serviceInstalled: "Servicio: instalado",
        .serviceNotInstalled: "Servicio: no instalado (blocker install)",
        .blockedCount: "Sitios bloqueados: %d",
        .pausedStatus: "EN PAUSA, el bloqueo vuelve en %@",
        .blockingOn: "Bloqueo: activado",
        .pendingRequest: "Solicitud pendiente: %@",
        .pendingWait: "  Espera %@ más para poder confirmar",
        .pendingReady: "  Lista para confirmar: blocker confirm (dentro de %@)",
        .pendingExpired: "  Caducada",
        .alreadyPending: "ya hay una solicitud pendiente (%@). Mira blocker status / blocker cancel",
        .requestLabel: "Solicitud: %@",
        .reasonPrompt: "¿De verdad lo necesitas? Escribe por qué lo haces (al menos %d caracteres):",
        .reasonTooShort: "motivo demasiado corto, no se abrió ninguna solicitud",
        .requestOpened: """

        Vale. Ejecuta `blocker confirm` dentro de %1$d min.
        Si no confirmas en los %2$d min siguientes, la solicitud se descarta.
        ¿Cambiaste de idea? blocker cancel
        """,
        .pauseRange: "la duración debe estar entre 1 y %d min",
        .removeUsage: "indica un sitio: blocker remove youtube.com",
        .notOnList: "%@ no está en la lista",
        .noPending: "No hay solicitudes pendientes.",
        .cancelled: "Solicitud cancelada. Buena decisión.",
        .tooEarly: "demasiado pronto, espera %@ más",
        .expiredRestart: "la solicitud caducó, tienes que empezar de nuevo",
        .yourReason: "Tu motivo: \"%@\"",
        .typeChallenge: "\nPara continuar, escribe a mano el texto de abajo. Las teclas incorrectas se ignoran, los espacios y las mayúsculas no importan, pegar no funciona:\n",
        .aborted: "cancelado",
        .uninstalled: "El bloqueador se ha eliminado.",
        .pausedDone: "En pausa. El bloqueo vuelve en %@.",
        .removedDone: "%@ se quitó de la lista.",
        .wrongText: "el texto no coincide. Inténtalo de nuevo: blocker confirm",
        .installFailed: "la instalación falló: %@",
        .serviceStartFailed: "no se pudo iniciar el servicio (launchctl %d)",
        .installed: """
        Instalado. El servicio arranca con el equipo y renueva el bloqueo cada %d s.
        Añade sitios: blocker add youtube.com   o   blocker add --preset social
        """,
        .daemonRoot: "el daemon debe ejecutarse como root",
        .actionPause: "pausar %d min",
        .actionRemove: "quitar %@ de la lista",
        .actionUninstall: "eliminar el bloqueador por completo",
        .chooseLanguage: "Elige un idioma (número o código):",
        .languageSet: "Idioma: %@",
        .invalidLanguage: "idioma desconocido. Opciones: %@",
        .presetSocial: "Redes sociales",
        .presetVideo: "Vídeo",
        .presetNews: "Noticias",
        .presetForums: "Foros",
        .countdown: "Faltan %@ para poder confirmar (Ctrl+C para salir, la solicitud sigue abierta)",
        .cooldownDone: "¡Se acabó el tiempo! Ya puedes confirmar (dentro de %d min).",
        .minutesLeft: "Faltan %d min para poder confirmar.",
        .helpHint: "¿Eres nuevo? Escribe `blocker help` para ver todos los comandos.",
    ]

    static let fr: [Key: String] = [
        .errorPrefix: "erreur : ",
        .sudoFailed: "impossible d'exécuter sudo",
        .saveFailed: "impossible d'enregistrer l'état : %@",
        .hostsWriteFailed: "impossible d'écrire le fichier hosts : %@",
        .pasteDetected: "Collage détecté. Tu dois le taper à la main.",
        .help: """
        blocker : un bloqueur de sites qui démarre avec le Mac et qu'il est difficile de couper

        Installation
          blocker install              Installe le service et le lance au démarrage
          blocker language [code]      Change la langue
        Sites
          blocker add <site> ...       Ajoute des sites (immédiat)
          blocker add --preset <nom>   Ajoute un groupe prédéfini (blocker presets)
          blocker list                 Sites bloqués
          blocker presets              Groupes prédéfinis
          blocker status               État
        Étapes difficiles (écrire une raison, attendre %1$d min, taper un long texte)
          blocker pause [min]          Pause temporaire (max %2$d min)
          blocker remove <site>        Retire un site de la liste
          blocker uninstall            Supprime tout
          blocker confirm              Confirme la demande en attente
          blocker wait                 Réaffiche le compte à rebours
          blocker cancel               Annule la demande en attente
        """,
        .invalidPreset: "groupe invalide. Options : %@",
        .invalidSite: "site invalide : %@",
        .addUsage: "indique un site : blocker add youtube.com",
        .allAlready: "Ils sont tous déjà dans la liste.",
        .added: "Ajoutés : %@",
        .listEmpty: "La liste est vide. Ajoute-en un : blocker add youtube.com",
        .serviceInstalled: "Service : installé",
        .serviceNotInstalled: "Service : non installé (blocker install)",
        .blockedCount: "Sites bloqués : %d",
        .pausedStatus: "EN PAUSE, le blocage revient dans %@",
        .blockingOn: "Blocage : actif",
        .pendingRequest: "Demande en attente : %@",
        .pendingWait: "  Attends encore %@ avant de pouvoir confirmer",
        .pendingReady: "  Prête à confirmer : blocker confirm (dans les %@)",
        .pendingExpired: "  Expirée",
        .alreadyPending: "une demande est déjà en attente (%@). Voir blocker status / blocker cancel",
        .requestLabel: "Demande : %@",
        .reasonPrompt: "En as-tu vraiment besoin ? Écris pourquoi tu le fais (au moins %d caractères) :",
        .reasonTooShort: "raison trop courte, aucune demande ouverte",
        .requestOpened: """

        OK. Lance `blocker confirm` dans %1$d min.
        Si tu ne confirmes pas dans les %2$d min suivantes, la demande est abandonnée.
        Tu as changé d'avis ? blocker cancel
        """,
        .pauseRange: "la durée doit être comprise entre 1 et %d min",
        .removeUsage: "indique un site : blocker remove youtube.com",
        .notOnList: "%@ n'est pas dans la liste",
        .noPending: "Aucune demande en attente.",
        .cancelled: "Demande annulée. Bonne décision.",
        .tooEarly: "trop tôt, attends encore %@",
        .expiredRestart: "la demande a expiré, tu dois recommencer",
        .yourReason: "Ta raison : « %@ »",
        .typeChallenge: "\nPour continuer, tape le texte ci-dessous à la main. Les mauvaises touches sont ignorées, les espaces et la casse ne comptent pas, le collage ne marche pas :\n",
        .aborted: "abandonné",
        .uninstalled: "Le bloqueur a été supprimé.",
        .pausedDone: "En pause. Le blocage revient dans %@.",
        .removedDone: "%@ a été retiré de la liste.",
        .wrongText: "le texte ne correspond pas. Réessaie : blocker confirm",
        .installFailed: "échec de l'installation : %@",
        .serviceStartFailed: "impossible de démarrer le service (launchctl %d)",
        .installed: """
        Installé. Le service démarre avec le Mac et renouvelle le blocage toutes les %d s.
        Ajoute des sites : blocker add youtube.com   ou   blocker add --preset social
        """,
        .daemonRoot: "le daemon doit tourner en root",
        .actionPause: "pause de %d min",
        .actionRemove: "retirer %@ de la liste",
        .actionUninstall: "supprimer complètement le bloqueur",
        .chooseLanguage: "Choisis une langue (numéro ou code) :",
        .languageSet: "Langue : %@",
        .invalidLanguage: "langue inconnue. Options : %@",
        .presetSocial: "Réseaux sociaux",
        .presetVideo: "Vidéo",
        .presetNews: "Actualités",
        .presetForums: "Forums",
        .countdown: "Encore %@ avant de pouvoir confirmer (Ctrl+C pour quitter, la demande reste ouverte)",
        .cooldownDone: "C'est l'heure ! Tu peux confirmer maintenant (dans les %d min).",
        .minutesLeft: "Encore %d min avant de pouvoir confirmer.",
        .helpHint: "Nouveau ? Tape `blocker help` pour voir toutes les commandes.",
    ]

    static let pt: [Key: String] = [
        .errorPrefix: "erro: ",
        .sudoFailed: "não foi possível executar o sudo",
        .saveFailed: "não foi possível salvar o estado: %@",
        .hostsWriteFailed: "não foi possível gravar o arquivo hosts: %@",
        .pasteDetected: "Colagem detectada. Você precisa digitar à mão.",
        .help: """
        blocker: um bloqueador de sites que inicia com o Mac e é difícil de desligar

        Instalação
          blocker install              Instala o serviço e o inicia na inicialização
          blocker language [código]    Muda o idioma
        Sites
          blocker add <site> ...       Adiciona sites (na hora)
          blocker add --preset <nome>  Adiciona um grupo pronto (blocker presets)
          blocker list                 Sites bloqueados
          blocker presets              Grupos prontos
          blocker status               Status
        Passos difíceis (escreva um motivo, espere %1$d min, digite um texto longo)
          blocker pause [min]          Pausa temporária (máx. %2$d min)
          blocker remove <site>        Remove um site da lista
          blocker uninstall            Remove tudo
          blocker confirm              Confirma o pedido pendente
          blocker wait                 Mostra a contagem regressiva de novo
          blocker cancel               Cancela o pedido pendente
        """,
        .invalidPreset: "grupo inválido. Opções: %@",
        .invalidSite: "site inválido: %@",
        .addUsage: "informe um site: blocker add youtube.com",
        .allAlready: "Todos já estão na lista.",
        .added: "Adicionados: %@",
        .listEmpty: "A lista está vazia. Adicione um: blocker add youtube.com",
        .serviceInstalled: "Serviço: instalado",
        .serviceNotInstalled: "Serviço: não instalado (blocker install)",
        .blockedCount: "Sites bloqueados: %d",
        .pausedStatus: "PAUSADO, o bloqueio volta em %@",
        .blockingOn: "Bloqueio: ativo",
        .pendingRequest: "Pedido pendente: %@",
        .pendingWait: "  Espere mais %@ para poder confirmar",
        .pendingReady: "  Pronto para confirmar: blocker confirm (dentro de %@)",
        .pendingExpired: "  Expirado",
        .alreadyPending: "já existe um pedido pendente (%@). Veja blocker status / blocker cancel",
        .requestLabel: "Pedido: %@",
        .reasonPrompt: "Você precisa mesmo disso? Escreva por que está fazendo isso (pelo menos %d caracteres):",
        .reasonTooShort: "motivo curto demais, nenhum pedido foi aberto",
        .requestOpened: """

        Certo. Rode `blocker confirm` daqui a %1$d min.
        Se não confirmar nos %2$d min seguintes, o pedido é descartado.
        Mudou de ideia? blocker cancel
        """,
        .pauseRange: "a duração deve ficar entre 1 e %d min",
        .removeUsage: "informe um site: blocker remove youtube.com",
        .notOnList: "%@ não está na lista",
        .noPending: "Nenhum pedido pendente.",
        .cancelled: "Pedido cancelado. Boa decisão.",
        .tooEarly: "cedo demais, espere mais %@",
        .expiredRestart: "o pedido expirou, você precisa começar de novo",
        .yourReason: "Seu motivo: \"%@\"",
        .typeChallenge: "\nPara continuar, digite à mão o texto abaixo. Teclas erradas são ignoradas, espaços e maiúsculas não importam, colar não funciona:\n",
        .aborted: "cancelado",
        .uninstalled: "O bloqueador foi removido.",
        .pausedDone: "Pausado. O bloqueio volta em %@.",
        .removedDone: "%@ foi removido da lista.",
        .wrongText: "o texto não confere. Tente de novo: blocker confirm",
        .installFailed: "a instalação falhou: %@",
        .serviceStartFailed: "não foi possível iniciar o serviço (launchctl %d)",
        .installed: """
        Instalado. O serviço inicia com o Mac e renova o bloqueio a cada %d s.
        Adicione sites: blocker add youtube.com   ou   blocker add --preset social
        """,
        .daemonRoot: "o daemon precisa rodar como root",
        .actionPause: "pausar por %d min",
        .actionRemove: "remover %@ da lista",
        .actionUninstall: "remover o bloqueador por completo",
        .chooseLanguage: "Escolha um idioma (número ou código):",
        .languageSet: "Idioma: %@",
        .invalidLanguage: "idioma desconhecido. Opções: %@",
        .presetSocial: "Redes sociais",
        .presetVideo: "Vídeo",
        .presetNews: "Notícias",
        .presetForums: "Fóruns",
        .countdown: "Faltam %@ para poder confirmar (Ctrl+C para sair, o pedido continua aberto)",
        .cooldownDone: "O tempo acabou! Você já pode confirmar (dentro de %d min).",
        .minutesLeft: "Faltam %d min para poder confirmar.",
        .helpHint: "Primeira vez? Digite `blocker help` para ver todos os comandos.",
    ]

    static let it: [Key: String] = [
        .errorPrefix: "errore: ",
        .sudoFailed: "impossibile eseguire sudo",
        .saveFailed: "impossibile salvare lo stato: %@",
        .hostsWriteFailed: "impossibile scrivere il file hosts: %@",
        .pasteDetected: "Incolla rilevato. Devi scriverlo a mano.",
        .help: """
        blocker: un blocco siti che parte all'avvio ed è difficile da spegnere

        Installazione
          blocker install              Installa il servizio e lo avvia all'avvio
          blocker language [codice]    Cambia la lingua
        Siti
          blocker add <sito> ...       Aggiunge siti (subito)
          blocker add --preset <nome>  Aggiunge un gruppo predefinito (blocker presets)
          blocker list                 Siti bloccati
          blocker presets              Gruppi predefiniti
          blocker status               Stato
        Passi difficili (scrivi un motivo, aspetta %1$d min, digita un testo lungo)
          blocker pause [min]          Pausa temporanea (max %2$d min)
          blocker remove <sito>        Toglie un sito dalla lista
          blocker uninstall            Rimuove tutto
          blocker confirm              Conferma la richiesta in sospeso
          blocker wait                 Mostra di nuovo il conto alla rovescia
          blocker cancel               Annulla la richiesta in sospeso
        """,
        .invalidPreset: "gruppo non valido. Opzioni: %@",
        .invalidSite: "sito non valido: %@",
        .addUsage: "indica un sito: blocker add youtube.com",
        .allAlready: "Sono già tutti nella lista.",
        .added: "Aggiunti: %@",
        .listEmpty: "La lista è vuota. Aggiungine uno: blocker add youtube.com",
        .serviceInstalled: "Servizio: installato",
        .serviceNotInstalled: "Servizio: non installato (blocker install)",
        .blockedCount: "Siti bloccati: %d",
        .pausedStatus: "IN PAUSA, il blocco torna tra %@",
        .blockingOn: "Blocco: attivo",
        .pendingRequest: "Richiesta in sospeso: %@",
        .pendingWait: "  Aspetta ancora %@ prima di poter confermare",
        .pendingReady: "  Pronta da confermare: blocker confirm (entro %@)",
        .pendingExpired: "  Scaduta",
        .alreadyPending: "c'è già una richiesta in sospeso (%@). Vedi blocker status / blocker cancel",
        .requestLabel: "Richiesta: %@",
        .reasonPrompt: "Ti serve davvero? Scrivi perché lo fai (almeno %d caratteri):",
        .reasonTooShort: "motivo troppo corto, nessuna richiesta aperta",
        .requestOpened: """

        OK. Esegui `blocker confirm` tra %1$d min.
        Se non confermi nei %2$d min successivi, la richiesta decade.
        Hai cambiato idea? blocker cancel
        """,
        .pauseRange: "la durata deve essere tra 1 e %d min",
        .removeUsage: "indica un sito: blocker remove youtube.com",
        .notOnList: "%@ non è nella lista",
        .noPending: "Nessuna richiesta in sospeso.",
        .cancelled: "Richiesta annullata. Ottima scelta.",
        .tooEarly: "troppo presto, aspetta ancora %@",
        .expiredRestart: "la richiesta è scaduta, devi ricominciare",
        .yourReason: "Il tuo motivo: \"%@\"",
        .typeChallenge: "\nPer continuare, scrivi a mano il testo qui sotto. I tasti sbagliati vengono ignorati, spazi e maiuscole non contano, incollare non funziona:\n",
        .aborted: "annullato",
        .uninstalled: "Il blocco è stato rimosso.",
        .pausedDone: "In pausa. Il blocco torna tra %@.",
        .removedDone: "%@ è stato tolto dalla lista.",
        .wrongText: "il testo non corrisponde. Riprova: blocker confirm",
        .installFailed: "installazione non riuscita: %@",
        .serviceStartFailed: "impossibile avviare il servizio (launchctl %d)",
        .installed: """
        Installato. Il servizio parte all'avvio e rinnova il blocco ogni %d s.
        Aggiungi siti: blocker add youtube.com   oppure   blocker add --preset social
        """,
        .daemonRoot: "il daemon deve girare come root",
        .actionPause: "pausa di %d min",
        .actionRemove: "togliere %@ dalla lista",
        .actionUninstall: "rimuovere completamente il blocco",
        .chooseLanguage: "Scegli una lingua (numero o codice):",
        .languageSet: "Lingua: %@",
        .invalidLanguage: "lingua sconosciuta. Opzioni: %@",
        .presetSocial: "Social media",
        .presetVideo: "Video",
        .presetNews: "Notizie",
        .presetForums: "Forum",
        .countdown: "Mancano %@ per poter confermare (Ctrl+C per uscire, la richiesta resta aperta)",
        .cooldownDone: "Tempo scaduto! Ora puoi confermare (entro %d min).",
        .minutesLeft: "Mancano %d min per poter confermare.",
        .helpHint: "Prima volta? Scrivi `blocker help` per vedere tutti i comandi.",
    ]

    static let ru: [Key: String] = [
        .errorPrefix: "ошибка: ",
        .sudoFailed: "не удалось запустить sudo",
        .saveFailed: "не удалось сохранить состояние: %@",
        .hostsWriteFailed: "не удалось записать файл hosts: %@",
        .pasteDetected: "Обнаружена вставка. Текст нужно набрать вручную.",
        .help: """
        blocker: блокировщик сайтов, который запускается при старте и который сложно отключить

        Установка
          blocker install              Установить службу и запускать её при старте
          blocker language [код]       Сменить язык
        Сайты
          blocker add <сайт> ...       Добавить сайты (сразу)
          blocker add --preset <имя>   Добавить готовую группу (blocker presets)
          blocker list                 Заблокированные сайты
          blocker presets              Готовые группы
          blocker status               Состояние
        Сложные шаги (напиши причину, подожди %1$d мин, набери длинный текст)
          blocker pause [мин]          Временная пауза (не более %2$d мин)
          blocker remove <сайт>        Убрать сайт из списка
          blocker uninstall            Удалить всё
          blocker confirm              Подтвердить ожидающий запрос
          blocker wait                 Снова показать обратный отсчёт
          blocker cancel               Отменить ожидающий запрос
        """,
        .invalidPreset: "неизвестная группа. Варианты: %@",
        .invalidSite: "некорректный сайт: %@",
        .addUsage: "укажи сайт: blocker add youtube.com",
        .allAlready: "Все уже в списке.",
        .added: "Добавлено: %@",
        .listEmpty: "Список пуст. Добавь сайт: blocker add youtube.com",
        .serviceInstalled: "Служба: установлена",
        .serviceNotInstalled: "Служба: не установлена (blocker install)",
        .blockedCount: "Заблокировано сайтов: %d",
        .pausedStatus: "ПАУЗА, блокировка вернётся через %@",
        .blockingOn: "Блокировка: включена",
        .pendingRequest: "Ожидающий запрос: %@",
        .pendingWait: "  Подожди ещё %@, прежде чем подтверждать",
        .pendingReady: "  Можно подтвердить: blocker confirm (в течение %@)",
        .pendingExpired: "  Истёк",
        .alreadyPending: "уже есть ожидающий запрос (%@). См. blocker status / blocker cancel",
        .requestLabel: "Запрос: %@",
        .reasonPrompt: "Тебе это правда нужно? Напиши, зачем ты это делаешь (не менее %d символов):",
        .reasonTooShort: "причина слишком короткая, запрос не создан",
        .requestOpened: """

        Хорошо. Запусти `blocker confirm` через %1$d мин.
        Если не подтвердишь в течение следующих %2$d мин, запрос отменится.
        Передумал? blocker cancel
        """,
        .pauseRange: "длительность должна быть от 1 до %d мин",
        .removeUsage: "укажи сайт: blocker remove youtube.com",
        .notOnList: "%@ нет в списке",
        .noPending: "Ожидающих запросов нет.",
        .cancelled: "Запрос отменён. Хорошее решение.",
        .tooEarly: "слишком рано, подожди ещё %@",
        .expiredRestart: "срок запроса истёк, начни заново",
        .yourReason: "Твоя причина: «%@»",
        .typeChallenge: "\nЧтобы продолжить, набери текст ниже вручную. Неверные клавиши игнорируются, пробелы и регистр не важны, вставка не работает:\n",
        .aborted: "отменено",
        .uninstalled: "Блокировщик удалён.",
        .pausedDone: "Пауза. Блокировка вернётся через %@.",
        .removedDone: "%@ убран из списка.",
        .wrongText: "текст не совпадает. Попробуй снова: blocker confirm",
        .installFailed: "установка не удалась: %@",
        .serviceStartFailed: "не удалось запустить службу (launchctl %d)",
        .installed: """
        Установлено. Служба запускается при старте и обновляет блокировку каждые %d с.
        Добавь сайты: blocker add youtube.com   или   blocker add --preset social
        """,
        .daemonRoot: "демон должен работать от root",
        .actionPause: "пауза на %d мин",
        .actionRemove: "убрать %@ из списка",
        .actionUninstall: "полностью удалить блокировщик",
        .chooseLanguage: "Выбери язык (номер или код):",
        .languageSet: "Язык: %@",
        .invalidLanguage: "неизвестный язык. Варианты: %@",
        .presetSocial: "Соцсети",
        .presetVideo: "Видео",
        .presetNews: "Новости",
        .presetForums: "Форумы",
        .countdown: "До подтверждения осталось %@ (Ctrl+C, чтобы выйти, запрос останется открытым)",
        .cooldownDone: "Время вышло! Теперь можно подтвердить (в течение %d мин).",
        .minutesLeft: "До подтверждения осталось %d мин.",
        .helpHint: "Впервые здесь? Набери `blocker help`, чтобы увидеть все команды.",
    ]
}
