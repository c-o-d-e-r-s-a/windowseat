# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · **Français** · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Traduction automatique, en attente de relecture par une personne de langue maternelle. La version anglaise ([README.md](../README.md)) fait référence.

**Une nouvelle vue chaque fois que vous ouvrez votre ordinateur portable.**

WindowSeat donne à votre bureau Windows un fond d'écran animé (une courte vidéo en boucle, comme un train au coucher du soleil ou de la neige sur un lac) et le change automatiquement pour vous. Chaque fond est affiché une fois avant qu'un seul ne se répète.

> **État : développement terminé.** La version 1 est disponible sur la [page des versions](../../../releases). Les versions Microsoft Store et winget sont en attente de validation.

---

## Ce qu'il vous faut

- Un ordinateur avec **Windows 10 ou Windows 11**
- Une connexion internet **uniquement pendant l'installation**. Ensuite, tout fonctionne hors ligne.

WindowSeat utilise l'application gratuite [Lively Wallpaper](https://github.com/rocksdanister/lively) pour lire les vidéos. Si vous ne l'avez pas, WindowSeat ouvre sa page dans le [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) pour que vous puissiez l'installer.

## Installer

Choisissez une méthode. Les trois sont gratuites et donnent la même application.

- **Microsoft Store** (le plus simple) : ouvrez WindowSeat dans le Microsoft Store et cliquez sur **Obtenir**. *(En attente de la validation de Microsoft. Pas encore disponible.)*
- **winget** : ouvrez le Terminal et tapez `winget install SaadAgaria.WindowSeat`. *(En attente de validation. Pas encore disponible.)*
- **Téléchargement** : téléchargez **`Windowseat-Setup.exe`** depuis la [page des versions](../../../releases) et double-cliquez dessus.
  - Si Windows affiche *« Windows a protégé votre ordinateur »*, cliquez sur **Informations complémentaires**, puis sur **Exécuter quand même**. Ce message apparaît pour les nouvelles applications qui ne sont pas encore très connues. Vous pouvez lire tout le code de WindowSeat sur cette page.

Vous n'avez pas besoin de mot de passe administrateur.

La première fois que vous ouvrez WindowSeat, un écran d'accueil vous pose deux questions :

1. **Quand votre fond doit-il changer ?**
2. **Télécharger le pack de fonds d'écran de départ ?** C'est une collection gratuite de fonds dans le domaine public (la taille est indiquée à côté de la case). La case n'est pas cochée au départ : cochez-la si vous voulez ces fonds. Si vous ne voulez utiliser que vos propres vidéos, laissez-la vide.

Cliquez sur **Commencer** : votre premier fond apparaît.

## L'application WindowSeat

Ouvrez **WindowSeat** depuis le menu Démarrer. Tout est au même endroit :

- **Fonds d'écran** : voyez tous les fonds de votre dossier, prévisualisez-les et appliquez tout de suite celui qui vous plaît.
- **Paramètres** : choisissez quand et comment les fonds changent.
- **Trouver plus de fonds d'écran** : de bons sites et mes propres recommandations.
- **À propos** : version, crédits et licence.

Vous n'avez pas besoin de laisser l'application ouverte. Les fonds continuent de changer après sa fermeture.

## Choisir quand il change

Dans l'application, allez dans **Paramètres** et choisissez une option :

| Option | Ce qui se passe |
|---|---|
| **Quand je réveille ou déverrouille mon ordinateur** *(par défaut)* | Un nouveau fond quand vous allumez, réveillez ou déverrouillez l'ordinateur |
| **Une fois par jour** | Un nouveau fond par jour |
| **Toutes les quelques heures** | Vous choisissez le nombre d'heures |
| **Seulement quand je démarre mon ordinateur** | Un nouveau fond uniquement après la connexion |
| **Jamais (je le change moi-même)** | Utilisez **Changer le fond maintenant** quand vous voulez |

Pour arrêter les changements automatiques pendant un moment, choisissez **Jamais (je le change moi-même)**. Pour les réactiver, choisissez votre option habituelle et cliquez sur **Enregistrer**.

## Ajouter ou supprimer des fonds

- **Ajouter les vôtres :** cliquez sur **Ouvrir mon dossier de fonds d'écran** dans l'application et déposez-y des fichiers vidéo (`.mp4`, `.webm`). WindowSeat les détecte automatiquement.
- **En supprimer un :** supprimez-le de ce dossier.
- **Supprimer tous les fonds de départ :** supprimez le dossier **Starter pack**.
- **Obtenir les fonds de départ plus tard :** cliquez sur **Télécharger les fonds d'écran de départ** sur la page Fonds d'écran de l'application.

## Trouver d'autres fonds

Ouvrez **Trouver plus de fonds d'écran** dans l'application, ou ouvrez ces pages (en anglais) :

- [Meilleurs sites de fonds d'écran](wallpaper-sites.md) : de bons endroits pour télécharger des fonds animés, et comment rester prudent.
- [Mes recommandations](my-recommendations.md) : mes fonds animés préférés, chacun avec un lien vers la page où le télécharger.

Téléchargez une vidéo, puis déposez-la dans votre dossier de fonds d'écran. C'est tout.

## Changer tout de suite

- Cliquez sur **Changer le fond maintenant** dans l'application ou dans le menu Démarrer, ou
- appuyez sur **Ctrl + Alt + W**.

## Accessibilité

- Vous pouvez utiliser tout WindowSeat au clavier.
- Il fonctionne avec le Narrateur de Windows et d'autres lecteurs d'écran. Il n'a été testé qu'avec le Narrateur.
- Il respecte le contraste élevé de Windows et prend en charge les langues qui s'écrivent de droite à gauche. L'arabe est la langue testée.
- Il existe en 13 langues.
- L'aperçu vidéo sert seulement à regarder. Vous pouvez tout faire depuis la liste et les boutons.
- Appuyez sur **Ctrl + Alt + W** depuis n'importe où pour changer le fond d'écran.

## Désinstaller

Ouvrez **Paramètres → Applications → Applications installées** de Windows, trouvez **WindowSeat** et cliquez sur **Désinstaller**. WindowSeat supprime tout ce qu'il a ajouté. Lively Wallpaper reste installé ; vous pouvez le supprimer de la même façon si vous le souhaitez.

## Votre vie privée

- WindowSeat **ne se connecte jamais à internet de lui-même**. Il n'a pas de compte, pas de publicité, pas de suivi et pas de recherche de mises à jour.
- Il se connecte dans un seul cas, et uniquement si vous êtes d'accord : pour télécharger le pack de fonds de départ depuis la page GitHub de ce projet.
- En cliquant sur **Obtenir Lively Wallpaper**, la page Microsoft Store de Lively s'ouvre dans votre navigateur. WindowSeat n'installe pas Lively pour vous.
- Le pack de départ est vérifié avec une empreinte (SHA256) avant d'être décompressé. S'il ne correspond pas exactement, il est supprimé : vous ne recevez donc que les fichiers que nous avons publiés.
- Vos fonds et vos paramètres restent sur votre ordinateur.
- Il s'exécute uniquement avec votre compte utilisateur, jamais en tant qu'administrateur.
- Si vous l'installez depuis le Microsoft Store ou winget, ceux-ci peuvent mettre WindowSeat à jour pour vous. C'est le Store ou winget qui le fait, pas WindowSeat.
- Lively Wallpaper est une autre application, avec sa propre recherche de mises à jour. Voir [la page de Lively](https://github.com/rocksdanister/lively) pour les détails.

## Questions

**Cela ralentit-il mon ordinateur ou vide-t-il ma batterie ?**
Lively met la vidéo en pause quand un jeu ou une application en plein écran est ouvert, et vous pouvez la faire s'arrêter sur batterie dans les paramètres de Lively. WindowSeat lui-même ne s'exécute qu'environ une seconde quand il change le fond. L'application ne s'exécute que pendant qu'elle est ouverte.

**J'ai deux écrans. Que se passe-t-il ?**
Vous pouvez afficher le même fond sur chaque écran, ou un fond différent sur chacun (dans Paramètres).

**Puis-je utiliser mes propres photos ?**
Oui. Les images et les GIF fonctionnent aussi, tant que Lively peut les lire.

## Contribuer

Les traductions, les suggestions de fonds d'écran et les rapports de bogues sont les bienvenus. Voir [CONTRIBUTING.md](../CONTRIBUTING.md) (en anglais). Le plus simple pour aider est de relire la traduction de votre langue.

## Crédits

- Créé par **Saad Agaria**.
- Lecture des fonds par [Lively Wallpaper](https://github.com/rocksdanister/lively) de rocksdanister.
- Tous les fonds du pack de départ sont dans le domaine public. L'auteur et la source de chacun sont indiqués dans [`packs/starter/pack.csv`](../packs/starter/pack.csv) et dans `credits.txt` dans votre dossier Starter pack.
- Les fonds des pages de recommandations appartiennent à leurs créateurs et ne sont pas inclus dans WindowSeat.

## Licence

Le code de WindowSeat est publié sous la [licence Apache 2.0](../LICENSE). Voir [NOTICE](../NOTICE) pour les crédits.
