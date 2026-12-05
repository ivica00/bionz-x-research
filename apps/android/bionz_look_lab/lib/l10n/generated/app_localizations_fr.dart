// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get languageName => 'Français';

  @override
  String get languageSystem => 'Système';

  @override
  String get navHome => 'Accueil';

  @override
  String get navLooks => 'Pellicules';

  @override
  String get navGallery => 'Galerie';

  @override
  String get navMods => 'Mods';

  @override
  String get navSettings => 'Réglages';

  @override
  String get close => 'Fermer';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get saving => 'Enregistrement…';

  @override
  String get clear => 'Effacer';

  @override
  String get allow => 'Autoriser';

  @override
  String get configure => 'Régler';

  @override
  String get start => 'Démarrer';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get syncNow => 'Synchroniser';

  @override
  String get startBackgroundSync => 'Lancer la synchro';

  @override
  String speed(String value) {
    return '$value Mo/s';
  }

  @override
  String get headConnectedLead => 'Connecté à ';

  @override
  String get headStoppedLead => 'Synchro ';

  @override
  String get headStoppedStrong => 'arrêtée';

  @override
  String get autoApplyTitle => 'Pellicule appliquée à l\'arrivée';

  @override
  String get autoApplyOff => 'Aucune (RAW seul)';

  @override
  String syncedPhotos(int count) {
    return 'Photos synchronisées ($count)';
  }

  @override
  String thisCameraOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cet appareil seulement · $count autres dans la Galerie',
      one: 'Cet appareil seulement · 1 autre dans la Galerie',
    );
    return '$_temp0';
  }

  @override
  String get emptyTitle => 'Aucune photo pour l\'instant';

  @override
  String emptyHintHome(String camera, String vowel) {
    String _temp0 = intl.Intl.selectLogic(vowel, {
      'yes': 'de l\'',
      'other': 'du ',
    });
    return 'Touchez la carte pour rejoindre le Wi-Fi $_temp0$camera.';
  }

  @override
  String get emptyHintGallery => 'Vos photos arrivent ici.';

  @override
  String get cardTapToStart => 'Touchez pour lancer la synchro';

  @override
  String get syncedLabel => 'synchronisées';

  @override
  String get tooltipSyncDetails => 'Détails de la synchro';

  @override
  String get syncOff => 'La synchro en arrière-plan est arrêtée.';

  @override
  String get syncPausedAndroidLimit =>
      'Android a mis la synchro en pause pour aujourd\'hui. Touchez Démarrer.';

  @override
  String get syncPausedAndroidRefused =>
      'Android a bloqué la synchro en arrière-plan. Touchez Démarrer.';

  @override
  String get syncPausedNoCamera =>
      'Aucun appareil depuis 10 min : synchro arrêtée. Touchez Démarrer.';

  @override
  String syncFilesWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers en attente sur l\'appareil',
      one: '$count fichier en attente sur l\'appareil',
    );
    return '$_temp0';
  }

  @override
  String get syncUpToDate => 'Tout est à jour.';

  @override
  String syncWaitingWifi(String ssid) {
    return 'Recherche de $ssid : allumez l\'appareil et WiFiSync.';
  }

  @override
  String get syncRawJpegNote => 'RAW+JPEG : l\'appareil n\'envoie que le RAW.';

  @override
  String syncReceiving(String file) {
    return 'Réception de $file';
  }

  @override
  String syncMoreWaiting(String speed, int count) {
    return '$speed · encore $count en attente sur l\'appareil';
  }

  @override
  String get galleryTitle => 'Galerie';

  @override
  String chipThisCamera(int count) {
    return 'Cet appareil ($count)';
  }

  @override
  String chipCamera(String id, int count) {
    return 'Appareil $id ($count)';
  }

  @override
  String chipAllCameras(int count) {
    return 'Tous les appareils ($count)';
  }

  @override
  String get looksTitle => 'Pellicules';

  @override
  String looksSubtitle(int stocks, int papers) {
    return '$stocks pellicules · $papers papiers · touchez pour appliquer à l\'arrivée';
  }

  @override
  String get tagCustom => 'PERSO';

  @override
  String get tagAutoApply => 'À L\'ARRIVÉE';

  @override
  String get tagAuto => 'AUTO';

  @override
  String get autoApplyOffCaption =>
      'Aucune pellicule : les photos arrivent telles quelles.';

  @override
  String autoApplyCaption(
    String stock,
    String paper,
    int dir,
    int halation,
    int grain,
  ) {
    return 'À l\'arrivée : $stock sur $paper · DIR $dir · Halo $halation · Grain $grain';
  }

  @override
  String get recentEdits => 'Retouches récentes';

  @override
  String get recentEditsSubtitle =>
      'Les photos que vous avez exportées avec une pellicule';

  @override
  String get recentEditsEmpty => 'Rien d\'exporté pour l\'instant.';

  @override
  String get actionsLabel => 'Actions';

  @override
  String photoInfo(String size, String kind) {
    return '$size Mo · $kind';
  }

  @override
  String get kindRaw => 'RAW 14 bits';

  @override
  String get kindJpeg => 'JPEG';

  @override
  String get editInLookLab => 'Retoucher dans Look Lab';

  @override
  String exportWith(String name) {
    return 'Exporter avec $name';
  }

  @override
  String get exportWithDetail =>
      'Enregistre un JPEG retouché à côté de l\'original';

  @override
  String exportedTo(String path, int ms) {
    return 'Exporté : $path ($ms ms)';
  }

  @override
  String get exportComplete => 'Export terminé.';

  @override
  String get wifiSettings => 'Réglages Wi-Fi';

  @override
  String get kvPipeline => 'Traitement';

  @override
  String lastError(String error) {
    return 'Dernière erreur : $error';
  }

  @override
  String get batteryNotice => 'Autorisez l\'usage illimité de la batterie.';

  @override
  String get transferLogs => 'Journal des transferts';

  @override
  String get noLogs => 'Aucun transfert pour l\'instant.';

  @override
  String photoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String get cameraBrand => 'Sony';

  @override
  String get cameraModel => 'a6400';

  @override
  String get cameraSpecLine => 'ILCE-6400 · APS-C 24 Mpx · Wi-Fi 5 GHz';

  @override
  String get cameraStateOff => 'Non connecté · synchro arrêtée';

  @override
  String cameraStateReceiving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connecté · réception de $count photos',
      one: 'Connecté · réception de $count photo',
    );
    return '$_temp0';
  }

  @override
  String cameraStateDownloading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connecté · $count fichiers arrivent',
      one: 'Connecté · 1 fichier arrive',
    );
    return '$_temp0';
  }

  @override
  String get cameraStatePreviews => 'Connecté · aperçus en cours';

  @override
  String get cameraStateDownloadsPaused => 'Connecté · fichiers en pause';

  @override
  String get cameraStateReadingCard => 'Connecté · lecture de la carte';

  @override
  String get searchingHint => 'Allumez l\'appareil et WiFiSync.';

  @override
  String get factWaiting => 'En attente sur l\'appareil';

  @override
  String get factLastPhoto => 'Dernière photo';

  @override
  String get factSpeed => 'Vitesse de transfert';

  @override
  String get factNone => 'Aucune pour l\'instant';

  @override
  String get sinceJustNow => 'à l\'instant';

  @override
  String sinceMinutes(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String sinceHours(int hours) {
    return 'il y a $hours h';
  }

  @override
  String get startSyncing => 'Lancer la synchro';

  @override
  String get stopSyncing => 'Arrêter la synchro';

  @override
  String get techDetails => 'Détails techniques';

  @override
  String get kvNetwork => 'Réseau Wi-Fi';

  @override
  String get kvChannel => 'Canal';

  @override
  String get kvAddress => 'Adresse';

  @override
  String get kvCameraId => 'Identifiant';

  @override
  String get kvPower => 'Alimentation';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get groupConnection => 'Connexion à l\'appareil';

  @override
  String get groupTransfer => 'Transfert';

  @override
  String get groupHistory => 'Historique des photos';

  @override
  String get groupBackground => 'Arrière-plan';

  @override
  String get groupStorage => 'Où sont enregistrées vos photos';

  @override
  String get groupLanguage => 'Langue';

  @override
  String get stateConnected => 'Connecté';

  @override
  String get stateWaiting => 'Recherche de votre appareil…';

  @override
  String get headBlockedStrong => 'bloquée';

  @override
  String get tryAgainNow => 'Réessayer maintenant';

  @override
  String get troubleStorageFull => 'Le stockage du téléphone est plein';

  @override
  String get troubleStorageFullHint =>
      'Libérez de la place : les photos arriveront ensuite d\'elles-mêmes.';

  @override
  String get troubleSaveRefused =>
      'Les photos ne peuvent pas être enregistrées sur le téléphone';

  @override
  String get troubleSaveRefusedHint =>
      'Vérifiez que le stockage du téléphone est disponible, puis réessayez.';

  @override
  String get troubleDamaged => 'Une photo est arrivée abîmée';

  @override
  String get troubleDamagedHint =>
      'L\'app la redemande à l\'appareil d\'elle-même.';

  @override
  String get troubleCamera => 'L\'appareil a refusé une photo';

  @override
  String get troubleCameraHint =>
      'Si cela se répète, éteignez puis rallumez WiFiSync sur l\'appareil.';

  @override
  String get troubleOther => 'Les photos ne passent pas';

  @override
  String get troubleOtherHint =>
      'La cause est dans Détails techniques, sur la page de l\'appareil.';

  @override
  String get powerActive => 'allumé';

  @override
  String get powerStandby => 'en veille';

  @override
  String get powerOff => 'éteint';

  @override
  String get headWaitingLead => 'Recherche de votre ';

  @override
  String get fieldWifiName => 'Nom du Wi-Fi de l\'appareil';

  @override
  String get fieldWifiPassword => 'Mot de passe Wi-Fi';

  @override
  String get showPassword => 'Afficher le mot de passe';

  @override
  String get hidePassword => 'Masquer le mot de passe';

  @override
  String get suggestNetwork =>
      'Rejoindre le Wi-Fi de l\'appareil automatiquement';

  @override
  String get suggestNetworkDetail =>
      'Pendant la synchro. Internet reste sur les données mobiles.';

  @override
  String get advanced => 'Avancé';

  @override
  String get advancedHelp => 'Par défaut : 192.168.122.1, port 8765.';

  @override
  String get fieldCameraAddress => 'Adresse de l\'appareil';

  @override
  String get fieldPort => 'Port';

  @override
  String get undoChanges => 'Annuler les modifications';

  @override
  String get connectionSaved => 'Connexion à l\'appareil enregistrée.';

  @override
  String get testConnection => 'Tester la connexion';

  @override
  String get testingConnection => 'Test en cours…';

  @override
  String get testingConnectionLong => 'On interroge l\'appareil…';

  @override
  String testOk(String id) {
    return 'L\'appareil $id a répondu. Tout est prêt.';
  }

  @override
  String testOkBand(String id, String band) {
    return 'L\'appareil $id a répondu, en Wi-Fi $band.';
  }

  @override
  String get testNotOnCameraWifi =>
      'Le téléphone n\'est pas sur le Wi-Fi de l\'appareil. Rejoignez-le dans les Paramètres Wi-Fi.';

  @override
  String get testPasswordInvalid =>
      'Mot de passe impossible : 8 à 63 caractères, sans accents.';

  @override
  String get testNoAnswer =>
      'L\'appareil ne répond pas. Est-il allumé et proche ?';

  @override
  String get testWifiSyncOff =>
      'Le Wi-Fi de l\'appareil marche, mais WiFiSync n\'est pas lancé.';

  @override
  String get testUnknown =>
      'Le test n\'a pas pu aboutir. Réessayez dans un instant.';

  @override
  String get testOkPlain => 'L\'appareil a répondu. Tout est prêt.';

  @override
  String testOkSyncing(String id) {
    return 'Connecté · synchro en cours avec l\'appareil $id.';
  }

  @override
  String get testOkSyncOff => 'Lancez la synchro pour recevoir les photos.';

  @override
  String get testBusy =>
      'L\'appareil est occupé à envoyer des photos. Réessayez dans un instant.';

  @override
  String get testCameraError =>
      'Erreur de l\'appareil. Éteignez puis rallumez WiFiSync.';

  @override
  String get testNotOnCameraWifiJoin =>
      'Le téléphone n\'est pas encore sur le Wi-Fi de l\'appareil : connectez-vous d\'ici.';

  @override
  String get testPhoneWifiOff =>
      'Le Wi-Fi du téléphone est coupé : activez-le, puis refaites le test.';

  @override
  String get addressCustomNotice =>
      'L\'app utilise une autre adresse que celle de l\'appareil.';

  @override
  String get useDefaultAddress => 'Utiliser l\'adresse de l\'appareil';

  @override
  String get defaultAddressRestored => 'Adresse de l\'appareil rétablie.';

  @override
  String get testWrongAddressHint =>
      'Le téléphone est sur le bon Wi-Fi, mais l\'adresse de l\'appareil diffère.';

  @override
  String get instantPreview => 'Aperçu immédiat des RAW';

  @override
  String get instantPreviewDetail =>
      'La photo s\'affiche dès la prise de vue, avant la fin du RAW.';

  @override
  String get historyEmpty => 'Aucune photo pour l\'instant';

  @override
  String get historyEmptyDetail =>
      'Les photos apparaissent ici, appareil par appareil.';

  @override
  String historyCamera(String id) {
    return 'Appareil $id';
  }

  @override
  String historyThisCamera(String id) {
    return 'Appareil $id · cet appareil';
  }

  @override
  String historyDetail(String photos, String date) {
    return '$photos · dernière le $date';
  }

  @override
  String get forget => 'Oublier';

  @override
  String get clearAllHistory => 'Effacer tout l\'historique';

  @override
  String get clearAllHistoryDetail => 'Pour tous les appareils.';

  @override
  String get historyNote => 'Oublier ne supprime aucun fichier du téléphone.';

  @override
  String get forgetTitle => 'Oublier les photos de cet appareil ?';

  @override
  String forgetBody(String photos, String id) {
    return '$photos de l\'appareil $id quittent la liste. Les fichiers restent sur le téléphone.';
  }

  @override
  String forgotten(String id) {
    return 'Photos de l\'appareil $id oubliées.';
  }

  @override
  String get clearTitle => 'Effacer tout l\'historique ?';

  @override
  String clearBody(String photos) {
    return 'Les $photos quittent la liste. Les fichiers restent sur le téléphone.';
  }

  @override
  String get clearAction => 'Effacer l\'historique';

  @override
  String get historyCleared => 'Historique effacé.';

  @override
  String get batteryTitle => 'Continuer écran éteint';

  @override
  String get batteryOn => 'Activé.';

  @override
  String get batteryOff =>
      'Android peut suspendre les transferts. Touchez Régler et choisissez Sans restriction.';

  @override
  String get storageNow => 'Vos photos sont enregistrées dans';

  @override
  String get storageGalleryDetail =>
      'Album BionzLookLab. RAW intacts ; retouches en JPEG à côté.';

  @override
  String storageFolderDetail(String gallery) {
    return 'Visible aussi dans Fichiers. RAW intacts ; retouches en JPEG dans $gallery.';
  }

  @override
  String storageUnavailable(String gallery) {
    return 'Dossier indisponible : les photos vont dans $gallery.';
  }

  @override
  String get storageChoose => 'Choisir un dossier';

  @override
  String get storageOpenInFiles => 'Ouvrir dans Fichiers';

  @override
  String get storageUseGallery => 'Revenir à la galerie';

  @override
  String storageSavedIn(String place) {
    return 'Les photos seront enregistrées dans $place.';
  }

  @override
  String get storageRefused =>
      'Ce dossier ne peut pas être utilisé. Choisissez-en un autre.';

  @override
  String get storageOpenFailed =>
      'Aucune application ne peut ouvrir ce dossier.';

  @override
  String get storageSdCard => 'Carte SD';

  @override
  String get storagePhoneRoot => 'Mémoire du téléphone';

  @override
  String get storageChosenFolder => 'Dossier choisi';

  @override
  String get editorCancel => 'Annuler';

  @override
  String get editorUndo => 'Annuler l\'action';

  @override
  String get editorRedo => 'Rétablir';

  @override
  String get editorExport => 'Exporter';

  @override
  String get tooltipHistogram => 'Histogramme';

  @override
  String get tooltipSplit => 'Avant / après côte à côte';

  @override
  String get tooltipHoldOriginal => 'Maintenir pour voir l\'original';

  @override
  String get badgePreview => 'APERÇU';

  @override
  String get badgePreviewRaw => 'APERÇU • RAW…';

  @override
  String get tagOriginal => 'ORIGINAL';

  @override
  String get tagOriginalRaw => 'ORIGINAL RAW 14 BITS';

  @override
  String get paperLabel => 'PAPIER';

  @override
  String get resetZero => 'Remettre à 0';

  @override
  String get toolPresets => 'Préréglages';

  @override
  String get toolFilm => 'Pellicule';

  @override
  String get toolLight => 'Lumière';

  @override
  String get toolColor => 'Couleur';

  @override
  String get toolDetail => 'Détail';

  @override
  String get paramExposure => 'Exposition';

  @override
  String get paramContrast => 'Contraste';

  @override
  String get paramHighlights => 'Hautes lumières';

  @override
  String get paramShadows => 'Ombres';

  @override
  String get paramWhites => 'Blancs';

  @override
  String get paramBlacks => 'Noirs';

  @override
  String get paramTemp => 'Température';

  @override
  String get paramTint => 'Teinte';

  @override
  String get paramVibrance => 'Vibrance';

  @override
  String get paramSaturation => 'Saturation';

  @override
  String get paramDirCouplers => 'Coupleurs DIR';

  @override
  String get paramHalation => 'Halo';

  @override
  String get paramGrain => 'Grain';

  @override
  String get paramFade => 'Délavé';

  @override
  String get paramStructure => 'Structure';

  @override
  String get paramClarity => 'Clarté';

  @override
  String get paramSharpen => 'Netteté';

  @override
  String get paramVignette => 'Vignetage';

  @override
  String get presetsSheetTitle => 'Préréglages SpektraFilm';

  @override
  String get presetsSheetBody =>
      'Gardez ces réglages comme pellicule, ou repartez d\'un scan neutre.';

  @override
  String get presetsSheetDivider => 'Ce rendu';

  @override
  String get savePreset => 'Enregistrer le préréglage';

  @override
  String get savePresetDetail =>
      'Donnez-lui un nom, et appliquez-le aux photos qui arrivent si vous voulez';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get resetDetail =>
      'Pellicule et scan neutres, chaque curseur revient à sa valeur par défaut';

  @override
  String get autoApplyOffShort => 'Aucune pellicule à l\'arrivée.';

  @override
  String autoApplyOnArrival(String name) {
    return 'Appliqué à l\'arrivée : $name';
  }

  @override
  String savedPhoto(String path, int ms) {
    return 'Enregistré : $path ($ms ms)';
  }

  @override
  String get gradedExported => 'Photo retouchée exportée.';

  @override
  String exportFailed(String error) {
    return 'Échec de l\'export : $error';
  }

  @override
  String get savePresetTitle => 'Enregistrer le préréglage SpektraFilm';

  @override
  String get presetNameLabel => 'Nom du préréglage';

  @override
  String get presetNameHint => 'ex. Rue chaude 400';

  @override
  String get presetAutoApply =>
      'Appliquer à toutes les photos qui arrivent de l\'appareil';

  @override
  String get presetDefaultName => 'Ma pellicule';

  @override
  String presetCopyName(String name) {
    return '$name perso';
  }

  @override
  String presetSavedAuto(String name) {
    return '« $name » enregistré et appliqué aux nouvelles photos.';
  }

  @override
  String presetSaved(String name) {
    return 'Préréglage « $name » enregistré.';
  }

  @override
  String get liveSyncing => 'Synchronisation depuis l\'appareil';

  @override
  String get livePaused => 'En attente de l\'appareil';

  @override
  String get liveHeld => 'En pause';

  @override
  String liveCount(int done, int total) {
    return '$done sur $total';
  }

  @override
  String liveRemaining(String size) {
    return '$size restants';
  }

  @override
  String liveRemainingEta(String size, String eta) {
    return '$size restants · $eta';
  }

  @override
  String livePreviews(int done, int total) {
    return 'Chargement des aperçus · $done sur $total';
  }

  @override
  String liveOnCamera(int count) {
    return 'Sur l\'appareil · $count';
  }

  @override
  String liveTileOnCamera(String name) {
    return '$name, sur l\'appareil';
  }

  @override
  String liveTileArriving(String name) {
    return '$name, en cours de copie';
  }

  @override
  String liveLaneNew(int count) {
    return 'Nouvelles prises de vue : $count en route';
  }

  @override
  String liveLaneAsked(int count) {
    return 'Demandées : $count en route';
  }

  @override
  String liveLaneOlder(int done, int total, String size) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Photos plus anciennes : $doneString sur $totalString téléchargées · encore $size à télécharger';
  }

  @override
  String get liveTileNext => 'À SUIVRE';

  @override
  String get liveTileDone => 'REÇUE';

  @override
  String liveTileUpNext(String name) {
    return '$name, à suivre';
  }

  @override
  String get liveGetItNow => 'Récupérer maintenant';

  @override
  String liveGetItNowQueued(String name) {
    return 'La photo $name arrive juste après.';
  }

  @override
  String liveInOrder(String name) {
    return '$name arrive à son tour : l\'appareil envoie dans l\'ordre.';
  }

  @override
  String get cameraLogTitle => 'Journal de l\'appareil';

  @override
  String get cameraLogShare => 'Partager le journal';

  @override
  String get cameraLogNote =>
      'Messages de l\'appareil, gardés sur le téléphone.';

  @override
  String get cameraLogEmpty => 'Rien de l\'appareil pour l\'instant.';

  @override
  String liveStillOnCamera(String name) {
    return '$name est encore sur l\'appareil.';
  }

  @override
  String get etaUnderMinute => 'moins d\'une minute';

  @override
  String etaMinutes(int minutes) {
    return 'environ $minutes min';
  }

  @override
  String etaHours(int hours, int minutes) {
    return 'environ $hours h $minutes min';
  }

  @override
  String sizeKb(String value) {
    return '$value Ko';
  }

  @override
  String sizeMb(String value) {
    return '$value Mo';
  }

  @override
  String sizeGb(String value) {
    return '$value Go';
  }

  @override
  String etaHoursOnly(int hours) {
    return 'environ $hours h';
  }

  @override
  String livePhotosHeader(int camera, int synced) {
    String _temp0 = intl.Intl.pluralLogic(
      synced,
      locale: localeName,
      other: '$synced synchronisées',
      one: '$synced synchronisée',
    );
    return 'Photos ($camera sur l\'appareil, $_temp0)';
  }

  @override
  String get exportNeedsFullPhoto =>
      'La photo complète n\'est pas encore arrivée.';

  @override
  String get cameraLinkAction => 'Se connecter au Wi-Fi de l\'appareil';

  @override
  String get cameraLinkConnecting => 'Connexion…';

  @override
  String cameraLinkJoining(String ssid) {
    return 'Demande de $ssid à Android… Confirmez dans sa fenêtre.';
  }

  @override
  String cameraLinkConnected(String ssid) {
    return 'Connecté à $ssid (photos seulement).';
  }

  @override
  String cameraLinkSearching(String ssid) {
    return 'Recherche de votre appareil… Le téléphone rejoint $ssid dès son retour.';
  }

  @override
  String get cameraLinkWifiOff =>
      'Le Wi-Fi du téléphone est coupé : activez-le.';

  @override
  String get cameraLinkTurnOnWifi => 'Activer le Wi-Fi';

  @override
  String cameraLinkNotFound(String ssid) {
    return '$ssid introuvable. Allumez l\'appareil et WiFiSync (MENU → Mods).';
  }

  @override
  String cameraLinkNotJoined(String ssid) {
    return 'Le téléphone n\'a pas rejoint $ssid. Vérifiez le mot de passe et la distance, puis touchez Se connecter.';
  }

  @override
  String cameraLinkRefused(String ssid) {
    return 'Android a refusé $ssid. Touchez Se connecter et choisissez $ssid dans sa fenêtre.';
  }

  @override
  String cameraLinkTimeout(String ssid) {
    return 'Pas de réponse de $ssid. Rapprochez-vous, puis touchez Se connecter.';
  }

  @override
  String get cameraLinkBadPassword =>
      'Mot de passe impossible : 8 à 63 caractères, sans accents.';

  @override
  String get cameraLinkNeedsPermission =>
      'Autorisez « Appareils à proximité » (ou Position) pour l\'app, puis touchez Se connecter.';

  @override
  String get cameraLinkLost =>
      'Le Wi-Fi de l\'appareil a disparu. Touchez Se connecter à son retour.';

  @override
  String get cameraLinkAsleepHint =>
      'Appareil en veille ? Appuyez à mi-course sur le déclencheur.';

  @override
  String cameraLinkError(String error) {
    return 'Impossible de demander le Wi-Fi de l\'appareil à Android : $error';
  }

  @override
  String get cameraLinkSavedTip =>
      'Réseau de l\'appareil enregistré à la main ? Oubliez-le dans les Paramètres Wi-Fi.';

  @override
  String get groupSetup => 'Configuration';

  @override
  String get obReplayTitle => 'Refaire la configuration';

  @override
  String obReplayDetail(String model) {
    return 'Appareil : $model.';
  }

  @override
  String get obReplayAction => 'Ouvrir';

  @override
  String obStepOf(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String get obContinue => 'Continuer';

  @override
  String get obBack => 'Retour';

  @override
  String get obClose => 'Fermer la configuration';

  @override
  String get obSkipSetup => 'Passer';

  @override
  String get obWelcomeLead =>
      'Vos photos arrivent sur votre téléphone au fil de la prise de vue, ';

  @override
  String get obWelcomeStrong => 'avec votre rendu pellicule.';

  @override
  String get obWelcomeBody =>
      'Sans compte ni internet : le téléphone rejoint le Wi-Fi de l\'appareil.';

  @override
  String get obWelcomeStart => 'Commencer';

  @override
  String get obLanguageTitle => 'Langue';

  @override
  String get obLanguageBody => 'Modifiable plus tard dans les Réglages.';

  @override
  String obLanguageSystemDetail(String name) {
    return 'Comme le téléphone ($name)';
  }

  @override
  String get obCameraTitle => 'Votre appareil';

  @override
  String obCameraBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boîtiers',
      one: '1 boîtier',
    );
    return 'Les photos arrivent par WiFiSync, un mod de l\'appareil ($_temp0 pour l\'instant).';
  }

  @override
  String get obGroupSupported => 'Compatible WiFiSync';

  @override
  String get obGroupNotYet => 'Pas encore compatible';

  @override
  String obCameraFirmware(String firmware, String first, String second) {
    return 'Firmware $firmware, dans ses deux versions internes ($first et $second).';
  }

  @override
  String obCameraFirmwareOne(String firmware, String build) {
    return 'Firmware $firmware, version interne $build.';
  }

  @override
  String get obCameraEarly =>
      'WiFiSync a tourné sur un ILCE-6400 (version 8.2.5.7). Les autres versions ne sont testées que hors appareil.';

  @override
  String get obNotYetDetail =>
      'Ni WiFiSync ni mods pour ces boîtiers pour l\'instant.';

  @override
  String obCameraUnsupportedNote(String model) {
    return 'Le $model ne peut pas encore envoyer de photos. Vous pouvez quand même finir.';
  }

  @override
  String get obInstallTitle => 'Installer WiFiSync sur l\'appareil';

  @override
  String obInstallBody(String mod) {
    return 'Onglet Mods : cochez « $mod », puis Installer. À refaire après chaque extinction de l\'appareil.';
  }

  @override
  String obInstallBodyComputer(String model) {
    return 'Sur votre $model, les mods s\'installent depuis un ordinateur (Mod Manager).';
  }

  @override
  String get obInstall1Title => 'Installer le Mod Loader';

  @override
  String get obInstall1Detail =>
      'Mod Manager sur ordinateur, appareil en USB (Stockage de masse).';

  @override
  String get obInstall2Title => 'Ajouter WiFiSync sur la carte';

  @override
  String get obInstall2Detail =>
      'Copiez WiFiSync.mod et wifisync.cfg (nom et mot de passe Wi-Fi) dans le dossier mods de la carte.';

  @override
  String get obInstall3Title => 'L\'activer';

  @override
  String get obInstall3Detail =>
      'Sur l\'appareil : MENU → Mods → WiFiSync, puis bouton central.';

  @override
  String get obInstallNote => 'Coupez WiFiSync avant d\'éteindre l\'appareil.';

  @override
  String get obInstallGuide => 'Ouvrir le guide d\'installation';

  @override
  String obInstallGuideFailed(String url) {
    return 'Impossible d\'ouvrir le lien. Sur un ordinateur, allez sur $url';
  }

  @override
  String get obWifiTitle => 'Wi-Fi de l\'appareil';

  @override
  String get obWifiBody =>
      'Avec WiFiSync, l\'appareil crée son Wi-Fi et le téléphone s\'y connecte.';

  @override
  String get obWifiCfgHint =>
      'Reprenez le nom et le mot de passe de ssid= et psk= dans wifisync.cfg.';

  @override
  String get obWifiPasswordLength =>
      'Un mot de passe Wi-Fi compte de 8 à 63 caractères, sans lettres accentuées.';

  @override
  String get obUseDefaults => 'Valeurs par défaut';

  @override
  String get obPermsTitle => 'Autorisations';

  @override
  String get obPermsBody =>
      'Autorisez ce que vous voulez : chaque ligne dit ce qui change.';

  @override
  String get obPermNotifTitle => 'Notifications';

  @override
  String get obPermNotifReason =>
      'Affiche la progression et un bouton Arrêter pendant les transferts.';

  @override
  String get obPermNotifSkip =>
      'Sans elles, l\'état de la synchro n\'apparaît pas dans les notifications.';

  @override
  String get obPermNearbyTitle => 'Appareils Wi-Fi à proximité';

  @override
  String get obPermNearbyReason =>
      'Pour utiliser le Wi-Fi de l\'appareil. Jamais pour vous localiser.';

  @override
  String get obPermLocationTitle => 'Position';

  @override
  String get obPermLocationReason =>
      'Ici, le Wi-Fi passe par la position. L\'app ne vous localise pas.';

  @override
  String get obPermWifiSkip =>
      'Sans elle, rejoignez le Wi-Fi de l\'appareil depuis les Paramètres.';

  @override
  String get obPermBatteryTitle => 'Batterie sans restriction';

  @override
  String get obPermBatteryReason => 'Les transferts continuent écran éteint.';

  @override
  String get obPermBatterySkip =>
      'Sans elle, Android peut mettre les transferts en pause écran éteint.';

  @override
  String get obPermAllow => 'Autoriser';

  @override
  String get obPermAllowed => 'Autorisé';

  @override
  String get obPermOpenSettings => 'Ouvrir les réglages';

  @override
  String get obPermBlocked => 'Désactivé dans les Paramètres d\'Android.';

  @override
  String get obPermSkipNow => 'Passer pour l\'instant';

  @override
  String get obPermLater =>
      'Modifiables plus tard dans les Paramètres d\'Android.';

  @override
  String get obLookTitle => 'Pellicule à l\'arrivée';

  @override
  String get obLookBody =>
      'Un rendu appliqué à chaque photo à l\'arrivée, ou aucun. L\'original reste intact.';

  @override
  String get obDoneTitle => 'C\'est prêt';

  @override
  String get obDoneBody =>
      'Activez WiFiSync sur l\'appareil, puis lancez la synchro.';

  @override
  String obDoneBodyUnsupported(String model) {
    return 'WiFiSync ne tourne pas encore sur le $model : aucune photo n\'arrivera.';
  }

  @override
  String get obSumLanguage => 'Langue';

  @override
  String get obSumCamera => 'Appareil';

  @override
  String get obSumWifi => 'Wi-Fi de l\'appareil';

  @override
  String get obSumPermissions => 'Autorisations';

  @override
  String obSumPermsCount(int granted, int total) {
    return '$granted sur $total autorisées';
  }

  @override
  String get obSumLook => 'Pellicule';

  @override
  String get obChange => 'Modifier';

  @override
  String get obStartSyncing => 'Lancer la synchro';

  @override
  String get obLater => 'Plus tard';

  @override
  String get obOpenApp => 'Ouvrir l\'app';

  @override
  String get obWifiLater => 'Configurer plus tard';

  @override
  String get obSumWifiLater => 'À faire plus tard';

  @override
  String get obSetUpNow => 'Configurer';

  @override
  String get obDoneBodyWifiLater =>
      'Connectez l\'appareil depuis l\'Accueil quand il est allumé.';

  @override
  String get connectCameraHint => 'Connecter votre appareil';

  @override
  String liveUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photos illisibles pour l\'instant : redemandées plus tard.',
      one: '1 photo illisible pour l\'instant : redemandée plus tard.',
    );
    return '$_temp0';
  }

  @override
  String get syncSuspendUnprotected =>
      'WiFiSync peut s\'arrêter si l\'appareil se met en veille : réglez la mise en veille au plus long.';

  @override
  String get obGroupModsOnly => 'Mods seulement, depuis un ordinateur';

  @override
  String get obModsOnlyDetail =>
      'Pas encore de WiFiSync, mais des mods depuis un ordinateur.';

  @override
  String obCameraModsFirmware(String firmware) {
    return 'Mods pour le firmware $firmware, depuis un ordinateur';
  }

  @override
  String obDetectedWifi(String camera) {
    return 'Détecté en Wi-Fi : $camera';
  }

  @override
  String obDetectedUsb(String camera) {
    return 'Détecté en USB : $camera';
  }

  @override
  String obDetectedDiffers(String camera) {
    return 'L\'app a lu un $camera sur cet appareil, pas celui choisi ici.';
  }

  @override
  String obUseDetected(String model) {
    return 'Prendre le $model';
  }

  @override
  String obBuildMismatch(String cameraBuild, String packageBuild) {
    return 'L\'appareil est en version $cameraBuild (WiFiSync : $packageBuild) : WiFiSync ne s\'allumera pas.';
  }

  @override
  String obInstallPackage(String build) {
    return 'Votre appareil est en version interne $build : WiFiSync est fait pour elle.';
  }

  @override
  String obInstallPackageAny(String firmware, String first, String second) {
    return 'WiFiSync est fait pour le firmware $firmware ($first et $second). Vérifiez-le dans le menu de l\'appareil.';
  }

  @override
  String obInstallPackageOne(String firmware, String build) {
    return 'WiFiSync est fait pour le firmware $firmware ($build). Vérifiez-le dans le menu de l\'appareil.';
  }

  @override
  String obCompatTitle(String model) {
    return 'Ce qui marche avec le $model';
  }

  @override
  String obCompatBody(String cameras) {
    return 'WiFiSync n\'existe que pour : $cameras.';
  }

  @override
  String obCompatCamera(String model, String firmware) {
    return '$model (firmware $firmware)';
  }

  @override
  String get obCompatPhotosTitle => 'Photos en Wi-Fi';

  @override
  String obCompatPhotosNo(String model) {
    return 'Pas encore : pas de WiFiSync pour le $model.';
  }

  @override
  String get obCompatModsTitle => 'Mods';

  @override
  String obCompatModsYes(String model, String firmware) {
    return 'Oui, depuis un ordinateur : mods du Mod Manager pour le $model ($firmware).';
  }

  @override
  String obCompatModsNo(String model) {
    return 'Pas encore : le Mod Manager n\'a pas de mods pour le $model.';
  }

  @override
  String get obCompatLooksTitle => 'Pellicules';

  @override
  String get obCompatLooksYes => 'Oui : choisissez une pellicule maintenant.';

  @override
  String get obCompatOtherTitle => 'Un appareil avec WiFiSync';

  @override
  String get obCompatOtherYes =>
      'Reconnu dès qu\'il se connecte : l\'app passe dessus d\'elle-même.';

  @override
  String cameraFirmwareFact(String version) {
    return 'FW $version';
  }

  @override
  String cameraBuildFact(String build) {
    return '(version interne $build)';
  }

  @override
  String get cameraUnknownBuild =>
      'WiFiSync, version interne inconnue de l\'app';

  @override
  String cameraNotListed(String model) {
    return '$model, absent de la liste du projet';
  }

  @override
  String get cardNoWifiSync => 'Pas encore de WiFiSync pour cet appareil';

  @override
  String deviceNoWifiSyncTitle(String model) {
    return 'WiFiSync n\'existe pas encore pour le $model';
  }

  @override
  String get deviceNoWifiSyncBody =>
      'Aucune photo ne peut arriver de cet appareil pour l\'instant. Vous pouvez en choisir un autre ici.';

  @override
  String get changeCamera => 'Changer d\'appareil';

  @override
  String get syncAnyway => 'Synchroniser quand même';

  @override
  String get detectedSourceWifi => 'Détecté en Wi-Fi';

  @override
  String get detectedSourceUsb => 'Détecté en USB';

  @override
  String get detectedNone => 'Choisi dans la configuration, pas encore détecté';

  @override
  String detectedSwitched(String camera, String previous) {
    return '$camera détecté : l\'app l\'utilise à la place du $previous.';
  }

  @override
  String get groupCamera => 'Votre appareil';

  @override
  String get kvModel => 'Modèle';

  @override
  String get kvFirmware => 'Firmware';

  @override
  String get kvBuild => 'Version interne';

  @override
  String get kvPackage => 'Paquet WiFiSync';

  @override
  String get kvCardFolder => 'Dossier de la carte';

  @override
  String get cardFolderAll => 'Tous les dossiers DCF';

  @override
  String historyDetailIdentified(String camera, String photos, String date) {
    return '$camera · $photos · dernière le $date';
  }

  @override
  String get syncNowNothing => 'Rien de nouveau sur l\'appareil.';

  @override
  String syncNowComing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos arrivent',
      one: '$count photo arrive',
    );
    return '$_temp0';
  }

  @override
  String get syncNowNotConnected => 'L\'appareil n\'est pas encore connecté.';

  @override
  String get modsTitle => 'Mods';

  @override
  String get modsHelpTitle => 'Comment ça marche';

  @override
  String get modsHowTo => 'Comment faire';

  @override
  String get modsChooseTitle => 'Votre appareil';

  @override
  String get modsChooseIntro =>
      'Les mods suivent l\'appareil choisi ici. Un appareil branché et vérifié est choisi tout seul.';

  @override
  String modsChooseVersion(String version) {
    return 'Version $version';
  }

  @override
  String modsChooseSameMenu(String firmware) {
    return 'Les deux affichent le firmware $firmware. Branchez l\'appareil pour savoir laquelle est la vôtre.';
  }

  @override
  String get modsChooseOthers => 'Pas encore de mods';

  @override
  String get modsUnknownVersion => 'version inconnue';

  @override
  String get modsTabUntilOff => 'Jusqu\'à l\'extinction';

  @override
  String modsAvailableTitle(String model) {
    return 'Disponibles pour votre $model';
  }

  @override
  String get modsAvailableNote =>
      'Ils s\'effacent à l\'extinction de l\'appareil.';

  @override
  String modsNotYetTitle(String model) {
    return 'Pas encore pour votre $model';
  }

  @override
  String modsTriedReal(String model) {
    return 'Essayé sur un vrai $model';
  }

  @override
  String get modsTriedSimulation => 'Essayé en simulation seulement';

  @override
  String modsOnlyBuilds(String builds) {
    return 'Seulement pour la version $builds.';
  }

  @override
  String modsWhyOtherBuild(String builds, String build) {
    return 'Existe pour la version $builds, pas encore pour votre version $build.';
  }

  @override
  String modsWhyOtherBody(
    String other,
    String otherVowel,
    String model,
    String modelVowel,
  ) {
    String _temp0 = intl.Intl.selectLogic(otherVowel, {
      'yes': 'l\'',
      'other': 'le ',
    });
    String _temp1 = intl.Intl.selectLogic(modelVowel, {
      'yes': 'l\'',
      'other': 'le ',
    });
    return 'Existe pour $_temp0$other, pas encore pour $_temp1$model.';
  }

  @override
  String get modsWhyKeepsSetting =>
      'Garde un réglage après l\'extinction : pas encore sur le téléphone.';

  @override
  String modsWhyUnknownBuild(String builds) {
    return 'Fait pour la version $builds : version de votre appareil non reconnue.';
  }

  @override
  String get modsWhyMissingFile =>
      'Ce fichier manque dans cette version de l\'app : mettez l\'app à jour.';

  @override
  String modsWhyNotOnPhone(String model) {
    return 'Pas encore sur le téléphone pour votre $model.';
  }

  @override
  String modsNoneForModel(String model) {
    return 'Pas encore de mods pour votre $model';
  }

  @override
  String get modsNoneForCamera => 'Pas encore de mods pour cet appareil';

  @override
  String modsNoneBody(String models) {
    return 'Pour l\'instant, les mods existent pour : $models.';
  }

  @override
  String get modsOwnTitle => 'Ajouter mon propre fichier .mod';

  @override
  String modsOwnFor(String camera) {
    return 'Seulement un fichier fait pour votre $camera.';
  }

  @override
  String get modsOwnChoose => 'Choisir';

  @override
  String phoneModsInstallOn(int count, String model, String vowel) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mods ',
      one: '1 mod ',
      zero: '',
    );
    String _temp1 = intl.Intl.selectLogic(vowel, {
      'yes': 'l\'',
      'other': 'le ',
    });
    return 'Installer ${_temp0}sur $_temp1$model';
  }

  @override
  String get modsNoteOffline => 'Branchez l\'appareil pour installer.';

  @override
  String modsNoteOtherCamera(String camera) {
    return 'Branché : $camera. Choisissez-le en haut pour installer.';
  }

  @override
  String get modsSafeTitle => 'Sûr par défaut';

  @override
  String get modsSafeBody =>
      'Les mods s\'effacent à l\'extinction. Ce qui reste dans l\'appareil demande votre accord et peut être annulé.';

  @override
  String get modsChecking => 'Vérification de l\'appareil…';

  @override
  String get modsCheckAgain => 'Vérifier à nouveau';

  @override
  String get modsUnknownModel => 'Cet appareil';

  @override
  String get modsStateOffline => 'Branchez votre appareil';

  @override
  String get modsStateOfflineHint =>
      'Le téléphone le repère tout seul dès qu\'il est branché.';

  @override
  String get modsNextOffline =>
      'Batterie de l\'appareil au moins à moitié.\nSur l\'appareil : MENU → Réglage → Connexion USB → Stockage de masse.\nMode avion désactivé.\nBranchez l\'appareil allumé au téléphone avec un adaptateur USB-C OTG.';

  @override
  String get modsStateAttached => 'Appareil branché';

  @override
  String get modsStateAttachedHint =>
      'Touchez Vérifier l\'appareil. Lecture seule.';

  @override
  String get modsUsbNextAttached =>
      'Touchez Vérifier l\'appareil.\nSi Android demande l\'accès USB, choisissez OK.\nAttendez Terminé avant de débrancher.';

  @override
  String modsStateFound(String model) {
    return '$model : d\'abord une préparation unique, sur ordinateur';
  }

  @override
  String get modsStateFoundHint =>
      'Une seule fois, avec le Mod Manager sur ordinateur.';

  @override
  String get modsNextFound =>
      'Sur un ordinateur : Mod Manager → « Guided Setup » → « Install on my camera ».\nRedémarrez l\'appareil quand l\'ordinateur le demande.\nRebranchez l\'appareil au téléphone et touchez Vérifier l\'appareil.';

  @override
  String get modsUsbNoAnswerNext =>
      'Déjà préparé sur ordinateur ? Coupez le mode avion, redémarrez l\'appareil, vérifiez à nouveau.';

  @override
  String modsStateHelper(String model) {
    return '$model est prêt : choisissez vos mods';
  }

  @override
  String get modsStateHelperHint => 'Cochez des mods, puis Installer.';

  @override
  String get modsNextHelper => 'Cochez les mods voulus, puis Installer.';

  @override
  String modsStateReady(String model) {
    return '$model est prêt';
  }

  @override
  String get modsStateReadyHint =>
      'Activez ou coupez les mods sur l\'appareil : MENU → Mods.';

  @override
  String modsOnCameraNow(String mods) {
    return 'Sur l\'appareil en ce moment : $mods';
  }

  @override
  String get modsOnCameraNone => 'Aucun mod sur l\'appareil pour l\'instant.';

  @override
  String get modsStateCardMounted => 'Éjectez d\'abord la carte de l\'appareil';

  @override
  String get modsNextReady =>
      'Sur l\'appareil : MENU → Mods pour activer un mod. À réinstaller après chaque extinction.';

  @override
  String modsStateBlocked(String model) {
    return 'Les mods ne peuvent pas être installés sur cet appareil ($model)';
  }

  @override
  String get modsStateBlockedHint =>
      'Cet appareil et ce firmware n\'acceptent pas la préparation unique. Rien n\'a été modifié.';

  @override
  String get modsNextBlocked =>
      'Pas de mods pour cet appareil et ce firmware pour l\'instant. Rien n\'a été modifié.';

  @override
  String modsStateUnsupported(String model) {
    return '$model n\'est pas encore pris en charge';
  }

  @override
  String get modsStateUnsupportedHint => 'Rien n\'a été modifié.';

  @override
  String get modsNextUnsupported =>
      'Rien n\'a été modifié. Pour aider : Mod Manager → « Export Onboarding Bundle ».';

  @override
  String get modsStateUnavailable =>
      'Le téléphone n\'a pas pu utiliser son port USB';

  @override
  String get modsStateUnavailableHint =>
      'Fermez puis rouvrez l\'app, puis rebranchez l\'appareil.';

  @override
  String get modsNextUnavailable =>
      'Rouvrez l\'app et rebranchez l\'appareil, ou passez par le Mod Manager.';

  @override
  String get modsComputerTitle => 'Préparation unique, sur ordinateur';

  @override
  String get modsComputerBody =>
      'La première fois, un outil USB est placé sur l\'appareil depuis un ordinateur (Mod Manager, « Guided Setup »). « Restore camera to stock » le retire.';

  @override
  String get modsComputerDone => 'Déjà fait sur cet appareil.';

  @override
  String get modsDetect => 'Vérifier l\'appareil';

  @override
  String get modsCheckReadOnly => 'Lecture seule : rien n\'est écrit.';

  @override
  String get usbReading => 'Vérification de l\'appareil. Ne le débranchez pas.';

  @override
  String get usbDone => 'Vérification terminée.';

  @override
  String get modsNothingWritten =>
      'Lecture seule : rien n\'a été écrit sur l\'appareil.';

  @override
  String get usbSafetyTitle => 'Avant de brancher l\'appareil';

  @override
  String get usbSafetyFormat =>
      'Si Android propose de « configurer » ou formater la carte, refusez : vos photos seraient effacées.';

  @override
  String get usbSafetyFormatShort =>
      'Si Android vous propose de « configurer » la carte, refusez : vos photos seraient effacées.';

  @override
  String get usbSafetyAdapter =>
      'Un adaptateur USB-C OTG sur le téléphone, puis le câble de l\'appareil.';

  @override
  String get usbSafetyThisDevice =>
      '« USB contrôlé par » : choisissez « Cet appareil ».';

  @override
  String get usbSafetyUnplug => 'Ne débranchez pas avant Terminé.';

  @override
  String modsStage(String stage) {
    String _temp0 = intl.Intl.selectLogic(stage, {
      'card_mounted': 'Android a ouvert la carte de l\'appareil, le téléphone n\'a donc pas touché à l\'appareil. Éjectez d\'abord la carte : tirez les notifications, touchez la clé USB, puis Éjecter. Ne touchez jamais « configurer » : cela formaterait la carte.',
      'unknown_device': 'Cet appareil USB Sony n\'est pas un appareil photo en Stockage de masse, le téléphone n\'y a donc pas touché. Sur l\'appareil : MENU → Réglage → Connexion USB → Stockage de masse.',
      'done': 'Appareil vérifié.',
      'not_read': 'Appareil branché, pas encore vérifié.',
      'no_camera': 'Aucun appareil trouvé. Vérifiez le câble et que l\'appareil est allumé.',
      'unsupported_mode': 'L\'appareil n\'est pas en Stockage de masse. Sur l\'appareil : MENU → Réglage → Connexion USB → Stockage de masse, puis rebranchez-le.',
      'permission_denied': 'L\'accès USB a été refusé. Débranchez puis rebranchez l\'appareil, et choisissez OK quand Android le demande.',
      'unplugged': 'L\'appareil a été débranché.',
      'open_failed': 'Le téléphone n\'a pas pu ouvrir le port USB de l\'appareil. Débranchez l\'appareil, attendez 5 secondes, rebranchez-le.',
      'not_a_camera': 'Cet appareil USB n\'est pas un appareil photo Sony.',
      'transport_error':
          'L\'échange USB a échoué. Débranchez puis rebranchez l\'appareil.',
      'other': 'L\'appareil n\'a pas pu être vérifié ici.',
    });
    return '$_temp0';
  }

  @override
  String get modsTroubleNote => 'Ce que le téléphone a lu, et son journal.';

  @override
  String get modsFactCamera => 'Appareil';

  @override
  String get modsFactModel => 'Modèle';

  @override
  String get modsFactFirmware => 'Firmware';

  @override
  String get modsFactBuild => 'Version interne';

  @override
  String get modsFactDebugger => 'Outil USB (débogueur)';

  @override
  String get modsFactLoader => 'Chargeur de mods (Mod Loader)';

  @override
  String get modsFactPhoneFiles => 'Fichiers du téléphone';

  @override
  String get modsValueConnected => 'Branché';

  @override
  String get modsValueNotConnected => 'Non branché';

  @override
  String get modsValuePlugged => 'Branché';

  @override
  String get modsValueNotRead => 'Pas encore vérifié';

  @override
  String get modsValueInstalled => 'Installé';

  @override
  String get modsValueNotInstalled => 'Non installé';

  @override
  String get modsValueRunning => 'Actif';

  @override
  String get modsValueStaged => 'Copié, pas lancé';

  @override
  String get modsValueStopped => 'Arrêté';

  @override
  String get modsValueUnknown => 'Inconnu';

  @override
  String modsReachable(String version) {
    return 'Répond : $version';
  }

  @override
  String get modsNotReachable => 'Pas de réponse';

  @override
  String get modsCameraProgram => 'Programme de l\'appareil (im.elf)';

  @override
  String modsRunning(int pid) {
    return 'En marche, processus $pid';
  }

  @override
  String get modsFactModFiles => 'Mods sur l\'appareil';

  @override
  String get modsAbsent => 'Aucun';

  @override
  String get modsHooks => 'Accroches du menu';

  @override
  String get modsUptime => 'Allumé depuis';

  @override
  String get modsUsb => 'USB';

  @override
  String get modsUnknown => 'Inconnu';

  @override
  String get modsRawLog => 'Journal complet';

  @override
  String get modsCopyLog => 'Copier le journal';

  @override
  String get modsLogCopied => 'Journal copié';

  @override
  String get modsExportReceipts => 'Partager les comptes rendus';

  @override
  String modsExportedReceipts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers prêts à partager.',
      one: '1 fichier prêt à partager.',
      zero: 'Aucun compte rendu ni journal à partager pour l\'instant.',
    );
    return '$_temp0';
  }

  @override
  String modsForTarget(String model, String firmware, int count) {
    return 'Pour $model, firmware $firmware. Jusqu\'à $count mods actifs à la fois.';
  }

  @override
  String modsOnComputer(String name) {
    return 'Sur l\'ordinateur : « $name »';
  }

  @override
  String get modsMacWords =>
      'Textes exacts du Mod Manager de l\'ordinateur, traduits, avec l\'original anglais.';

  @override
  String get modsStatusVerified => 'Essayé sur un vrai appareil';

  @override
  String get modsStatusUsable => 'Fonctionne, moins testé';

  @override
  String get modsStatusExperimental => 'Expérimental';

  @override
  String get modsStatusSimulation => 'Essayé en simulation seulement';

  @override
  String get modsWorksWith => 'Compatible avec';

  @override
  String phoneModsNoLoader(String model) {
    return 'Le téléphone ne sait pas encore installer de mods sur votre $model : passez par un ordinateur.';
  }

  @override
  String get modsDevGroup => 'Tests pour développeurs';

  @override
  String modsExclusive(String group) {
    return 'Un seul mod $group peut être actif à la fois.';
  }

  @override
  String get modsAsksFirst => 'Demande votre accord avant d\'être installé.';

  @override
  String get modsMoreDetails => 'Détails';

  @override
  String get modsDetailWhat => 'Ce que ça fait';

  @override
  String get modsDetailKnow => 'À savoir';

  @override
  String get modsDetailTested => 'Niveau de test';

  @override
  String get modsDetailPowerOff => 'S\'efface quand vous éteignez l\'appareil.';

  @override
  String get modsDetailTick => 'Cocher ce mod';

  @override
  String get modsDetailUntick => 'Décocher ce mod';

  @override
  String get modsDetailRemove =>
      'Pour l\'enlever : décochez-le et touchez Installer, ou éteignez l\'appareil.';

  @override
  String get modsCatalogText => 'Détails du Mod Manager (ordinateur)';

  @override
  String get modsMacTitle => 'Titre';

  @override
  String get modsMacSummary => 'Résumé';

  @override
  String get modsMacWarning => 'Avertissement';

  @override
  String get modsMacStatus => 'Statut';

  @override
  String get modsFile => 'Fichier';

  @override
  String get modsPersistence => 'Durée';

  @override
  String get modsInEnglish => 'Texte original (anglais)';

  @override
  String get modsMacSays => 'Sur l\'ordinateur :';

  @override
  String get phoneModsNotOfficial => 'Hors version officielle';

  @override
  String phoneModsCustomSummary(String size) {
    return 'Votre fichier · $size';
  }

  @override
  String get phoneModsOldFormat => 'Ancien format de mod (v1)';

  @override
  String get phoneModsAutoOn => 'S\'active tout seul';

  @override
  String phoneModsRemoveCustom(String name) {
    return 'Retirer $name';
  }

  @override
  String phoneModsAdded(String name) {
    return 'Ajouté : $name';
  }

  @override
  String phoneModsRefused(String reason) {
    return 'Non ajouté : $reason';
  }

  @override
  String get phoneModsRefusedNotMod => 'Seuls les fichiers .mod sont acceptés.';

  @override
  String get phoneModsRefusedName =>
      'Nom en .mod, avec lettres, chiffres, points, tirets et soulignés seulement.';

  @override
  String get phoneModsRefusedReserved =>
      'Un mod intégré porte déjà ce nom de fichier. Renommez votre fichier.';

  @override
  String get phoneModsRefusedInvalid =>
      'Ce fichier est abîmé, ou ce n\'est pas un mod que l\'appareil sait charger.';

  @override
  String get phoneModsRefusedComputerOnly =>
      'Arrivederci s\'installe depuis un ordinateur : il peut laisser un changement de couleurs.';

  @override
  String get phoneModsRefusedRead =>
      'Le téléphone n\'a pas pu lire ou garder ce fichier. Réessayez.';

  @override
  String get phoneModsNoPicker =>
      'Pas de sélecteur de fichiers sur ce téléphone.';

  @override
  String get phoneModsIntro =>
      'Décochez un mod pour le retirer de l\'appareil.';

  @override
  String phoneModsFor(String model, String firmware, String build) {
    return '$model · firmware $firmware · version interne $build';
  }

  @override
  String phoneModsForModel(String model, String firmware) {
    return '$model · firmware $firmware';
  }

  @override
  String get phoneModsNeedsScan => 'Vérifiez d\'abord l\'appareil.';

  @override
  String get phoneModsReadyNote =>
      'Rien n\'est écrit avant votre confirmation.';

  @override
  String get phoneModsNoneSelected => 'Cochez au moins un mod.';

  @override
  String phoneModsBlockedNote(String reason) {
    return 'Installation impossible pour l\'instant : $reason';
  }

  @override
  String phoneModsIdentityUnconfirmed(String model, String firmware) {
    return '$model en firmware $firmware non confirmé : rien ne sera écrit. Rebranchez et vérifiez à nouveau.';
  }

  @override
  String get phoneModsPlanTitle => 'Avant d\'installer';

  @override
  String get phoneModsChangesTitle => 'Ce qui change';

  @override
  String get phoneModsCopy => 'Ajoutés à l\'appareil';

  @override
  String get phoneModsKeep => 'Déjà sur l\'appareil, inchangés';

  @override
  String get phoneModsKeptTitle =>
      'Installés depuis l\'ordinateur, gardés (le téléphone ne sait pas les installer)';

  @override
  String phoneModsRemoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ces $count mods sont retirés de l\'appareil',
      one: 'Retiré de l\'appareil',
    );
    return '$_temp0';
  }

  @override
  String get phoneModsRemoveSafe =>
      'Vos photos et la carte ne sont pas touchées.';

  @override
  String get phoneModsRemoveExplain =>
      'Sur l\'appareil mais pas cochés : cochez-les pour les garder. Coupez d\'abord tout mod activé.';

  @override
  String get phoneModsKnowTitle => 'À savoir';

  @override
  String get phoneModsWhat =>
      'Le chargeur et les mods cochés vont dans la mémoire de travail de l\'appareil. Environ une minute.';

  @override
  String get installWhere =>
      'Mémoire de travail seulement : rien sur la carte, rien d\'enregistré.';

  @override
  String get installWhereTech =>
      'Techniquement : des fichiers dans /tmp_bt et quelques modifications du programme de l\'appareil en marche (im.elf), tous deux en mémoire vive.';

  @override
  String get phoneModsUndo =>
      'Pour annuler : éteignez l\'appareil, sauf avertissement ci-dessous.';

  @override
  String get phoneModsCheckedShort =>
      'Le téléphone vérifie tout avant d\'écrire et s\'arrête au moindre écart.';

  @override
  String get phoneModsCheckedTitle => 'Ce que le téléphone vérifie';

  @override
  String get phoneModsChecked =>
      'Vérifié avant d\'écrire : les empreintes (SHA-256) de Mod Loader et de chaque mod du catalogue, chaque fichier personnel à nouveau avec les contrôles du Mod Manager, le modèle de l\'appareil et la disposition de son logiciel. L\'installateur vérifie ensuite les octets exacts du programme de l\'appareil et s\'arrête si quoi que ce soit diffère.';

  @override
  String get installRules =>
      'Batterie au-dessus de la moitié. Ne débranchez pas avant Terminé.';

  @override
  String get phoneModsWarnings => 'À lire avant de continuer';

  @override
  String phoneModsWarningLine(String mod, String warning) {
    return '$mod : $warning';
  }

  @override
  String get installBatteryOk =>
      'La batterie de l\'appareil est au-dessus de la moitié';

  @override
  String get phoneModsAcknowledge => 'J\'ai lu les avertissements ci-dessus';

  @override
  String get installContinue => 'Continuer';

  @override
  String get installConfirmTitle => 'Écrire sur l\'appareil maintenant ?';

  @override
  String phoneModsConfirmBody(int copy, int remove) {
    String _temp0 = intl.Intl.pluralLogic(
      copy,
      locale: localeName,
      other:
          'Le chargeur de mods et $copy mods vont dans la mémoire de travail de l\'appareil',
      one: 'Le chargeur de mods et 1 mod vont dans la mémoire de travail de l\'appareil',
      zero: 'Le chargeur de mods va dans la mémoire de travail de l\'appareil',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remove,
      locale: localeName,
      other: ', $remove sont retirés.',
      one: ', 1 est retiré.',
      zero: '.',
    );
    return '$_temp0$_temp1 Éteindre l\'appareil les efface.';
  }

  @override
  String phoneModsConfirmWarnings(String titles) {
    return 'Avertissements lus : $titles';
  }

  @override
  String get modsInstall => 'Installer sur l\'appareil';

  @override
  String get phoneModsProgressTitle => 'Installation des mods';

  @override
  String installStep(String step) {
    String _temp0 = intl.Intl.selectLogic(step, {
      'scan': 'Vérification de l\'appareil',
      'verify': 'Vérification des fichiers',
      'mlv2_sync': 'Copie vers l\'appareil',
      'receipt': 'Enregistrement du compte rendu',
      'other': 'En cours',
    });
    return '$_temp0';
  }

  @override
  String installUploaded(String name, int percent) {
    return '$name : $percent %';
  }

  @override
  String get modsLoaderName => 'Chargeur de mods';

  @override
  String get installDoNotUnplug => 'Ne débranchez pas l\'appareil.';

  @override
  String get installDoneTitle => 'Mods installés';

  @override
  String get phoneModsDoneBody =>
      'Sur l\'appareil : MENU → Mods, activez chaque mod.';

  @override
  String phoneModsOutcome(String outcome) {
    String _temp0 = intl.Intl.selectLogic(outcome, {
      'installed': 'Installé',
      'alreadyThere': 'Déjà sur l\'appareil',
      'removed': 'Retiré',
      'keptFromComputer': 'Gardé (installé depuis l\'ordinateur)',
      'openMenu': 'Mis à jour : ouvrez MENU sur l\'appareil',
      'other': 'Pas fait',
    });
    return '$_temp0';
  }

  @override
  String phoneModsReloadPending(String name) {
    return '$name : mis à jour. Ouvrez MENU sur l\'appareil pour charger la nouvelle version.';
  }

  @override
  String get installReceiptSaved =>
      'Compte rendu gardé sur le téléphone (Comment ça marche › Détails techniques).';

  @override
  String get phoneModsBlockedTitle => 'Installation impossible pour l\'instant';

  @override
  String get phoneModsNothingToDo =>
      'Rien à changer : l\'appareil a déjà ces mods et le chargeur de mods tourne.';

  @override
  String get installFailedTitle => 'Installation arrêtée';

  @override
  String get installFailedNothing => 'Rien n\'a été écrit sur l\'appareil.';

  @override
  String get installFailedRam =>
      'Rien de permanent. Éteignez puis rallumez l\'appareil pour effacer ce qui a été copié.';

  @override
  String installStoppedAt(String step) {
    return 'Arrêté à : $step';
  }

  @override
  String get modsErrNotRead =>
      'Vérifiez d\'abord l\'appareil, puis réessayez. Rien n\'a été écrit.';

  @override
  String get modsErrNotReady =>
      'L\'appareil n\'est plus prêt (débranché ou changé). Vérifiez-le à nouveau. Rien n\'a été écrit.';

  @override
  String get modsErrBusy =>
      'Patientez : le téléphone est encore occupé avec l\'appareil.';

  @override
  String get modsErrNoLoader =>
      'Il manque à cette version de l\'app les fichiers du chargeur de mods. Rien n\'a été écrit.';

  @override
  String get modsErrPlanNotShown =>
      'Le récapitulatif de ces mods n\'a pas été montré, rien n\'a donc été écrit. Touchez à nouveau Installer.';

  @override
  String get modsErrOtherCamera =>
      'Un autre appareil est branché. Vérifiez-le d\'abord. Rien n\'a été écrit.';

  @override
  String get modsErrCardMounted =>
      'Android a ouvert la carte : éjectez-la (notifications → clé USB → Éjecter), puis vérifiez à nouveau. Ne touchez jamais « configurer ». Rien n\'a été envoyé.';

  @override
  String get modsErrNoPermission =>
      'Accès USB refusé : vérifiez à nouveau et choisissez OK. Rien n\'a été écrit.';

  @override
  String get modsErrOpenFailed =>
      'Port USB inaccessible : débranchez, attendez 5 s, rebranchez. Rien n\'a été écrit.';

  @override
  String get modsErrUsbNothing =>
      'Connexion USB perdue : rebranchez, puis réessayez. Rien n\'a été écrit.';

  @override
  String get modsErrUsbWrote =>
      'Connexion USB perdue pendant l\'installation : éteignez puis rallumez l\'appareil pour effacer ce qui a été copié.';

  @override
  String modsErrUnplugged(String wrote) {
    String _temp0 = intl.Intl.selectLogic(wrote, {
      'yes': 'Appareil débranché pendant l\'installation : éteignez-le puis rallumez-le pour effacer ce qui a été copié.',
      'other':
          'Appareil débranché pendant l\'installation. Rien n\'a été écrit.',
    });
    return '$_temp0';
  }

  @override
  String get modsErrCameraChanged =>
      'L\'appareil a changé depuis sa vérification. Vérifiez-le à nouveau. Rien n\'a été écrit.';

  @override
  String get modsErrNeedsComputer =>
      'Cet appareil a d\'abord besoin de la préparation unique, faite depuis un ordinateur avec le Mod Manager.';

  @override
  String modsErrIdentity(String readModel, String code, String readFirmware) {
    return 'Lu : modèle $readModel, code produit $code, firmware $readFirmware.';
  }

  @override
  String get modsErrNoRoom =>
      'Mémoire de l\'appareil insuffisante : éteignez-le puis rallumez-le, et vérifiez à nouveau. Rien n\'a été écrit.';

  @override
  String get modsErrMemoryFull =>
      'Mémoire de l\'appareil pleine : éteignez-le puis rallumez-le, et vérifiez à nouveau. Rien n\'a été copié.';

  @override
  String modsErrNotRam(String wrote) {
    String _temp0 = intl.Intl.selectLogic(wrote, {
      'yes': 'Aucun fichier n\'a été copié.',
      'other': 'Rien n\'a été écrit.',
    });
    return 'Ici, un redémarrage n\'effacerait pas l\'installation : le téléphone s\'est arrêté. $_temp0 Éteignez puis rallumez l\'appareil.';
  }

  @override
  String get modsErrAirplane =>
      'L\'appareil a refusé la copie. Sur l\'appareil, désactivez le mode avion, puis réessayez.';

  @override
  String modsErrModOnBefore(String names) {
    return 'Pour retirer $names, coupez d\'abord tous les mods (MENU → Mods) ou redémarrez l\'appareil, puis vérifiez à nouveau. Rien n\'a été écrit.';
  }

  @override
  String modsErrModOnMid(String names) {
    return 'Un mod a été activé pendant l\'installation : $names n\'a pas été retiré. Coupez tous les mods ou redémarrez l\'appareil, puis vérifiez à nouveau.';
  }

  @override
  String get modsErrUnknownState =>
      'État de l\'appareil inconnu : éteignez-le puis rallumez-le, et réessayez.';

  @override
  String get modsErrFileCheck =>
      'Un fichier de mod n\'a pas passé sa vérification : réinstallez l\'app.';

  @override
  String get modsErrReload =>
      'Un mod n\'a pas pu être rechargé. Éteignez puis rallumez l\'appareil, puis réinstallez.';

  @override
  String modsErrExclusive(String a, String b) {
    return '$a et $b ne peuvent pas être actifs ensemble : décochez-en un.';
  }

  @override
  String modsErrTooMany(int count, int max) {
    return 'Trop de mods cochés ($count, $max au plus). Décochez-en.';
  }

  @override
  String get modsErrWrongModel =>
      'Ces mods sont pour un autre modèle d\'appareil.';

  @override
  String get modsErrNoCamera =>
      'Aucun appareil en Stockage de masse : vérifiez le câble, l\'adaptateur et l\'alimentation.';

  @override
  String get modsErrUnsupported =>
      'Ce modèle d\'appareil n\'est pas encore pris en charge. Rien n\'a été modifié.';

  @override
  String get modsErrGeneric =>
      'L\'installation s\'est arrêtée sur une erreur inattendue.';

  @override
  String get modsGuideEyebrow => 'Aide';

  @override
  String get modsGuideSource =>
      'D\'après le Guided Setup et le guide du Mod Manager.';

  @override
  String get guideHowTitle => 'Comment marchent les mods';

  @override
  String get guideHowSummary =>
      'Ce qui change sur l\'appareil, et pour combien de temps.';

  @override
  String get guideHowBody =>
      'Les mods s\'effacent quand vous éteignez l\'appareil : il redevient normal.\nLes changements permanents restent dans l\'appareil. Chacun vous demande d\'abord votre accord, et l\'ordinateur peut l\'annuler.\nVous activez ou coupez les mods sur l\'appareil lui-même, dans MENU → Mods.\nLe téléphone installe les mods. Les changements permanents et la préparation unique se font sur ordinateur.';

  @override
  String get guideConnectTitle => 'Brancher votre appareil';

  @override
  String get guideConnectSummary =>
      'Quatre points à vérifier avant de brancher.';

  @override
  String get guideNotFoundTitle => 'Appareil introuvable ?';

  @override
  String get guideNotFoundSummary => 'Câble, adaptateur et autres applis.';

  @override
  String get guideNotFoundBody =>
      'Utilisez le câble fourni avec l\'appareil. Certains câbles ne font que charger et ne transmettent pas de données.\nBranchez l\'adaptateur OTG directement sur le téléphone, sans hub USB.\nFermez les autres applis qui utilisent l\'appareil, comme Imaging Edge ou un import de photos.\nDébranchez le câble, attendez 5 secondes, puis rebranchez-le.';

  @override
  String get guideSwitchTitle => 'Activer ou couper un mod';

  @override
  String get guideSwitchSummary => 'Sur l\'appareil, dans MENU → Mods.';

  @override
  String get guideSwitchBody =>
      'Sur l\'appareil, appuyez sur MENU et ouvrez l\'onglet Mods pour activer ou couper une fonction.\nLes mods s\'effacent quand l\'appareil s\'éteint. Réinstallez-les la fois suivante.\nArrivederci : coupez-le toujours dans MENU → Mods avant d\'éteindre, sinon son changement de couleurs reste enregistré dans l\'appareil.';

  @override
  String get guideUndoTitle => 'Annuler et revenir à l\'origine';

  @override
  String get guideUndoSummary => 'Depuis l\'ordinateur, pour l\'instant.';

  @override
  String get guideUndoBody =>
      'Sur l\'ordinateur, la partie « What changed & undo » du Mod Manager liste chaque changement enregistré sur votre appareil.\n« Undo last install » annule la dernière installation.\n« Restore camera to stock » annule tout : les réglages reprennent leur valeur d\'avant et l\'outil USB est retiré.\nLes mods n\'ont besoin de rien : éteindre l\'appareil les efface.\nUne couleur enregistrée par Arrivederci (appareil éteint avec le mod actif) ne peut pas encore être annulée automatiquement.';

  @override
  String get modTitleMenuTouchFull => 'Menus tactiles';

  @override
  String get modPlainMenuTouchFull =>
      'L\'écran tactile dans les menus de l\'appareil.';

  @override
  String get modTitleArrivederci => 'Rendu ARRI pour la vidéo S-Log3';

  @override
  String get modPlainArrivederci =>
      'Les couleurs et la courbe « ARRI Classic » pour vos vidéos en S-Log3.';

  @override
  String get modWarnArrivederci =>
      'Pour la vidéo en S-Log3. Coupez-le avant d\'éteindre, sinon ses couleurs restent enregistrées.';

  @override
  String get modWarnArrivederciCurveOnly =>
      'Pour la vidéo en S-Log3. Sur cette version de l\'appareil, il ne change que la courbe : pas de changement de couleurs, rien n\'est enregistré à l\'extinction, un redémarrage revient à l\'origine. Coupez-le avant de filmer normalement.';

  @override
  String get modTitleRearLcd60fps => 'Écran arrière plus fluide';

  @override
  String get modPlainRearLcd60fps =>
      'L\'écran arrière à 60 images/s au lieu de 30.';

  @override
  String get modTitleModsTabLook => 'Icône de l\'onglet Mods';

  @override
  String get modPlainModsTabLook =>
      'Donne son icône à l\'onglet Mods du menu de l\'appareil, au lieu d\'une étoile.';

  @override
  String get modKnowModsTabLook => 'S\'active tout seul une fois installé.';

  @override
  String get modTitleOpenGateSensor => 'Vidéo Open Gate, étape 1';

  @override
  String get modPlainOpenGateSensor =>
      'Vidéo avec tout le capteur 3:2, dans un fichier 16:9. À essayer en premier.';

  @override
  String get modWarnOpenGateSensor =>
      'Testé en simulation seulement. Un seul mod Open Gate à la fois.';

  @override
  String get modTitleOpenGate32 => 'Vidéo Open Gate, 3:2';

  @override
  String get modPlainOpenGate32 => 'Filme en Open Gate 3:2 à 3240 × 2160.';

  @override
  String get modWarnOpenGate32 =>
      'Testé en simulation seulement. Essayez d\'abord l\'étape 1. Un seul mod Open Gate à la fois.';

  @override
  String get modTitleWifiSync => 'Photos vers le téléphone par Wi-Fi';

  @override
  String get modPlainWifiSync =>
      'Envoie vos photos au téléphone par le Wi-Fi de l\'appareil.';

  @override
  String get modWarnWifiSync =>
      'Coupez-le avant d\'éteindre. Changez le mot de passe dans wifisync.cfg : celui par défaut est public.';

  @override
  String get modTitleOpenGate5400Test => 'Test Open Gate 5400 (diagnostic)';

  @override
  String get modPlainOpenGate5400Test =>
      'Test de développeur d\'une lecture du capteur en 5400 × 3600.';

  @override
  String get modKnowOpenGate5400Test =>
      'Diagnostic seulement. Un seul mod Open Gate à la fois.';

  @override
  String get modTitleRcrawEnableTest => 'Test RAW plus de 8 bits (diagnostic)';

  @override
  String get modPlainRcrawEnableTest =>
      'Test de développeur qui bascule un réglage RAW et écrit un journal sur l\'appareil.';

  @override
  String get modKnowRcrawEnableTest => 'Diagnostic seulement.';

  @override
  String get modTitleRcrawW2Probe => 'Lecture RAW seule (diagnostic)';

  @override
  String get modPlainRcrawW2Probe =>
      'Sonde de développeur qui lit l\'état RAW sans rien changer.';

  @override
  String get modKnowRcrawW2Probe => 'Diagnostic seulement.';

  @override
  String get modTitlePhotonBin6mp => 'RAW 6 MP basse lumière';

  @override
  String get modPlainPhotonBin6mp =>
      'Regroupe les pixels en un RAW de 6 MP pour la basse lumière.';

  @override
  String get modKnowPhotonBin6mp =>
      'Expérimental, essayé en simulation seulement.';

  @override
  String get modTitleUsbStreamingTest =>
      'Test de streaming USB (simulation seulement)';

  @override
  String get modPlainUsbStreamingTest =>
      'Test de développeur pour le simulateur. Il refuse de tourner sur un vrai appareil.';

  @override
  String get modKnowUsbStreamingTest => 'Diagnostic seulement.';

  @override
  String get modTitleFilmSimulations => 'Rendus film Fujifilm';

  @override
  String get modPlainFilmSimulations =>
      '13 rendus Fujifilm et film pour vos photos et vos vidéos, à choisir dans un bandeau sur l\'image en direct.';

  @override
  String get modWarnFilmSimulations =>
      'Démarre en petit badge quand vous l\'activez dans MENU → Mods : choisissez un rendu pour l\'appliquer. Le couper remet les couleurs d\'origine de l\'appareil.';

  @override
  String get modTitleFilmPost => 'Grain et halo film sur les JPEG';

  @override
  String get modPlainFilmPost =>
      'Ajoute du grain film, un halo autour des zones claires, Color Chrome et de la clarté à vos photos JPEG, en suivant le rendu choisi dans Rendus film Fujifilm.';

  @override
  String get modWarnFilmPost =>
      'Va avec Rendus film Fujifilm : sans rendu choisi, vos JPEG restent tels quels. Activez-le ou coupez-le dans MENU → Mods.';

  @override
  String cardTileOnPhone(String name) {
    return '$name, sur le téléphone';
  }

  @override
  String get filterAll => 'Tout';

  @override
  String get filterNotOnPhone => 'Pas sur le téléphone';

  @override
  String get filterRaw => 'RAW';

  @override
  String get filterJpeg => 'JPEG';

  @override
  String get filterProtected => 'Protégées';

  @override
  String get cardNoMatch => 'Aucune photo ici.';

  @override
  String get downloadAll => 'Tout télécharger';

  @override
  String get cardEdit => 'Retoucher';

  @override
  String cardSizeEta(String size, String eta) {
    return '$size · $eta';
  }

  @override
  String get cardAsked => 'Téléchargement demandé.';

  @override
  String get cardCameraOff => 'Rallumez l\'appareil pour la télécharger.';

  @override
  String cardQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Téléchargement de $count fichiers.',
      one: 'Téléchargement de 1 fichier.',
      zero: 'Rien à télécharger.',
    );
    return '$_temp0';
  }

  @override
  String get cardQueuedCameraOff =>
      'Elle se téléchargera quand l\'appareil sera rallumé.';

  @override
  String get cardSmallPreview =>
      'Petit aperçu seulement : téléchargez-la pour la voir en grand.';

  @override
  String batchTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Télécharger $count photos ?',
      one: 'Télécharger 1 photo ?',
      zero: 'Télécharger ?',
    );
    return '$_temp0';
  }

  @override
  String batchBody(String size, String eta) {
    return '$size en tout, $eta.';
  }

  @override
  String batchBodyNoSpeed(String size) {
    return '$size en tout.';
  }

  @override
  String get batchNote => 'Pause et annulation possibles à tout moment.';

  @override
  String get batchPairs => 'Pour les photos prises en RAW+JPEG';

  @override
  String get pickBoth => 'Les deux';

  @override
  String get batchAction => 'Télécharger';

  @override
  String dlTitle(int done, int total) {
    return 'Téléchargement des fichiers : $done sur $total';
  }

  @override
  String dlPausedTitle(int done, int total) {
    return 'En pause : $done fichiers sur $total';
  }

  @override
  String get dlPause => 'Pause';

  @override
  String get dlResume => 'Reprendre';

  @override
  String get dlCancel => 'Annuler';

  @override
  String get dlCancelled =>
      'Arrêté. Les fichiers reçus restent sur le téléphone.';

  @override
  String previewsComing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Récupération des aperçus : encore $count',
      one: 'Récupération des aperçus : encore 1',
      zero: 'Récupération des aperçus : c\'est fini',
    );
    return '$_temp0';
  }

  @override
  String cardReading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lecture de la carte de l\'appareil : $count photos trouvées',
      one: 'Lecture de la carte de l\'appareil : 1 photo trouvée',
      zero: 'Lecture de la carte de l\'appareil…',
    );
    return '$_temp0';
  }

  @override
  String get cardNoCatalog =>
      'Ce WiFiSync n\'a pas de catalogue : aperçus d\'abord, fichier complet sur demande.';

  @override
  String get cardNeedsCatalog =>
      'Ces photos demandent la version de WiFiSync avec catalogue.';

  @override
  String cardGoneFromCamera(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos ne sont plus sur l\'appareil.',
      one: '1 photo n\'est plus sur l\'appareil.',
    );
    return '$_temp0';
  }

  @override
  String get editorFetchingFull =>
      'Récupération de la photo complète… L\'export suit.';

  @override
  String get dlPausedNote =>
      'Les fichiers complets attendent. Les aperçus continuent d\'arriver.';

  @override
  String syncStepFailed(String error) {
    String _temp0 = intl.Intl.selectLogic(error, {'other': ''});
    return 'Un problème avec l\'appareil : l\'app réessaie.$_temp0';
  }

  @override
  String cardFailedLine(String names) {
    return 'Pas reçu : $names. Réessayez depuis Téléchargements, dans la Galerie.';
  }

  @override
  String get editorPausedFull =>
      'Téléchargements en pause : reprenez-les pour exporter.';

  @override
  String get galleryDownloads => 'Téléchargements';

  @override
  String galleryDownloadsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Téléchargements, $count fichiers restants',
      one: 'Téléchargements, 1 fichier restant',
    );
    return '$_temp0';
  }

  @override
  String galleryCount(int total, int onPhone) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total photos',
      one: '1 photo',
    );
    return '$_temp0 · $onPhone sur le téléphone';
  }

  @override
  String galleryCountPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos sur le téléphone',
      one: '1 photo sur le téléphone',
      zero: 'Aucune photo sur le téléphone',
    );
    return '$_temp0';
  }

  @override
  String galleryConnected(String camera, String vowel, String state) {
    String _temp0 = intl.Intl.selectLogic(vowel, {
      'yes': 'à l\'',
      'other': 'au ',
    });
    return 'Connecté $_temp0$camera · $state';
  }

  @override
  String get galleryStateUpToDate => 'aperçus à jour';

  @override
  String get galleryStatePreviews => 'aperçus en cours';

  @override
  String get galleryStateReading => 'lecture de la carte';

  @override
  String galleryStateArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers arrivent',
      one: '1 fichier arrive',
    );
    return '$_temp0';
  }

  @override
  String get galleryStatePaused => 'téléchargements en pause';

  @override
  String gallerySummary(int count) {
    return '$count pas encore sur le téléphone';
  }

  @override
  String galleryProgress(int done, int total) {
    return 'Téléchargement : $done sur $total';
  }

  @override
  String galleryProgressPaused(int done, int total) {
    return 'En pause : $done sur $total';
  }

  @override
  String get gallerySeeList => 'Voir la liste';

  @override
  String galleryFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers pas reçus',
      one: '1 fichier pas reçu',
    );
    return '$_temp0';
  }

  @override
  String get legendPreview => 'Aperçu · sur l\'appareil';

  @override
  String get legendPreviewShort => 'Aperçu';

  @override
  String get legendWaiting => 'En attente';

  @override
  String get legendOnPhone => 'Sur le téléphone';

  @override
  String get markUpNext => 'En premier';

  @override
  String get dayToday => 'Aujourd\'hui';

  @override
  String get dayYesterday => 'Hier';

  @override
  String get dayUnknown => 'Sans date';

  @override
  String dayHeader(String day, int count) {
    return '$day · $count';
  }

  @override
  String tileWaiting(String name) {
    return '$name, en attente';
  }

  @override
  String tileUpNext(String name) {
    return '$name, en premier';
  }

  @override
  String tileDownloading(String name, int percent) {
    return '$name, téléchargement, $percent %';
  }

  @override
  String tileFailed(String name) {
    return '$name, pas reçu';
  }

  @override
  String dlCount(int done, int total) {
    return '$done sur $total';
  }

  @override
  String dlCountPaused(int done, int total) {
    return 'En pause · $done sur $total';
  }

  @override
  String get dlCancelAll => 'Tout annuler';

  @override
  String get dlFinishFirst => 'Le fichier en cours se termine d\'abord.';

  @override
  String dlInProgress(int count) {
    return 'En cours · $count';
  }

  @override
  String dlWaiting(int count) {
    return 'En attente · $count';
  }

  @override
  String dlWaitingMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Et $count autres',
      one: 'Et 1 autre',
    );
    return '$_temp0';
  }

  @override
  String get dlFinishingThenPause => 'Se termine, puis pause';

  @override
  String get dlFailedWhy => 'L\'appareil n\'a pas pu l\'envoyer';

  @override
  String get dlRetry => 'Réessayer';

  @override
  String get dlEmpty =>
      'Rien en cours. Les nouvelles photos arrivent en aperçu.';

  @override
  String dlKindSize(String kind, String size) {
    return '$kind · $size';
  }

  @override
  String get sheetPreview => 'Aperçu';

  @override
  String get sheetOnPhone => 'Sur le téléphone';

  @override
  String get sheetStillOnCamera =>
      'Le fichier complet est encore sur l\'appareil.';

  @override
  String get sheetFullOnPhone => 'Le fichier complet est sur le téléphone.';

  @override
  String get sheetFileToDownload => 'Fichier à télécharger';

  @override
  String sheetPickBoth(String size) {
    return 'Les deux · $size';
  }

  @override
  String get sheetGoesFirst => 'Passe avant les fichiers en attente.';

  @override
  String sheetEtaGoesFirst(String eta) {
    return '$eta. Passe avant les fichiers en attente.';
  }
}
