# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · **Français** · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Traduction automatique, en attente de relecture par une personne de langue maternelle. La version anglaise ([README.md](../README.md)) fait référence.

**Une nouvelle vue chaque fois que vous ouvrez votre ordinateur portable.**

WindowSeat donne à votre bureau Windows un fond d'écran animé (une courte vidéo en boucle, comme un train au coucher du soleil ou de la neige sur un lac) et le change automatiquement pour vous. Chaque fond est affiché une fois avant qu'un seul ne se répète.

> **État : en développement.** Pas encore prêt à être installé. Cette page décrit le fonctionnement prévu de WindowSeat.

---

## Ce qu'il vous faut

- Un ordinateur avec **Windows 10 ou Windows 11**
- Une connexion internet **uniquement pendant l'installation**. Ensuite, tout fonctionne hors ligne.

WindowSeat utilise l'application gratuite [Lively Wallpaper](https://github.com/rocksdanister/lively) pour lire les vidéos. Si vous ne l'avez pas, le programme d'installation la récupère pour vous depuis la source officielle.

## Installer

1. Téléchargez **`Windowseat-Setup.exe`** depuis la [page des versions](../../../releases).
2. Double-cliquez dessus.
   - Si Windows affiche *« Windows a protégé votre ordinateur »*, cliquez sur **Informations complémentaires**, puis sur **Exécuter quand même**. Ce message apparaît pour les nouvelles applications qui ne sont pas encore très connues. Vous pouvez lire tout le code de WindowSeat sur cette page.
3. Choisissez **quand votre fond doit changer**.
4. Laissez cochée la case **« Télécharger le pack de fonds d'écran de départ »** si vous voulez une collection de fonds gratuits prête à l'emploi (la taille est indiquée à côté de la case). Décochez-la si vous ne voulez utiliser que vos propres vidéos.
5. Cliquez sur **Installer**.

C'est tout. Vous n'avez pas besoin de mot de passe administrateur.

## Choisir quand il change

Ouvrez **Paramètres de WindowSeat** dans le menu Démarrer et choisissez une option :

| Option | Ce qui se passe |
|---|---|
| **À chaque fois que je reviens sur mon ordinateur** *(par défaut)* | Un nouveau fond quand vous allumez, réveillez ou déverrouillez l'ordinateur |
| **Une fois par jour** | Un nouveau fond par jour |
| **Toutes les quelques heures** | Vous choisissez le nombre d'heures |
| **Seulement quand je démarre mon ordinateur** | Un nouveau fond uniquement après la connexion |
| **Jamais (je le change moi-même)** | Utilisez **Changer le fond maintenant** quand vous voulez |

## Ajouter ou supprimer des fonds

- **Ajouter les vôtres :** cliquez sur **Ouvrir mon dossier de fonds d'écran** dans les paramètres et déposez-y des fichiers vidéo (`.mp4`, `.webm`). WindowSeat les détecte automatiquement.
- **En supprimer un :** supprimez-le de ce dossier.
- **Supprimer tous les fonds de départ :** supprimez le dossier **Starter pack**.
- **Obtenir les fonds de départ plus tard :** cliquez sur **Télécharger les fonds de départ** dans les paramètres.

## Trouver d'autres fonds

Cliquez sur **Trouver d'autres fonds** dans les paramètres, ou ouvrez ces pages (en anglais) :

- [Meilleurs sites de fonds d'écran](wallpaper-sites.md) : de bons endroits pour télécharger des fonds animés, et comment rester prudent.
- [Mes recommandations](my-recommendations.md) : mes fonds animés préférés, chacun avec un lien vers la page où le télécharger.

Téléchargez une vidéo, puis déposez-la dans votre dossier de fonds d'écran. C'est tout.

## Changer tout de suite

- Cliquez sur **Changer le fond maintenant** dans le menu Démarrer, ou
- appuyez sur **Ctrl + Alt + W**.

## Désinstaller

Ouvrez **Paramètres → Applications → Applications installées** de Windows, trouvez **WindowSeat** et cliquez sur **Désinstaller**. WindowSeat supprime tout ce qu'il a ajouté. Lively Wallpaper reste installé ; vous pouvez le supprimer de la même façon si vous le souhaitez.

## Votre vie privée

- WindowSeat **ne se connecte jamais à internet de lui-même**. Il n'a pas de compte, pas de publicité, pas de suivi et pas de recherche de mises à jour.
- Il se connecte dans deux cas seulement, et uniquement si vous êtes d'accord :
  - pour installer Lively si vous ne l'avez pas ;
  - pour télécharger le pack de fonds de départ depuis la page GitHub de ce projet.
- Le pack de départ est vérifié avec une empreinte (SHA256) avant d'être décompressé. S'il ne correspond pas exactement, il est supprimé : vous ne recevez donc que les fichiers que nous avons publiés.
- Vos fonds et vos paramètres restent sur votre ordinateur.
- Il s'exécute uniquement avec votre compte utilisateur, jamais en tant qu'administrateur.
- Lively Wallpaper est une autre application, avec sa propre recherche de mises à jour. Voir [la page de Lively](https://github.com/rocksdanister/lively) pour les détails.

## Questions

**Cela ralentit-il mon ordinateur ou vide-t-il ma batterie ?**
Lively met la vidéo en pause quand un jeu ou une application en plein écran est ouvert, et vous pouvez la faire s'arrêter sur batterie dans les paramètres de Lively. WindowSeat lui-même ne s'exécute qu'environ une seconde quand il change le fond.

**J'ai deux écrans. Que se passe-t-il ?**
Vous pouvez afficher le même fond sur chaque écran, ou un fond différent sur chacun (dans les paramètres).

**Puis-je utiliser mes propres photos ?**
Oui. Les images et les GIF fonctionnent aussi, tant que Lively peut les lire.

## Crédits

- Lecture des fonds par [Lively Wallpaper](https://github.com/rocksdanister/lively) de rocksdanister.
- Tous les fonds du pack de départ sont dans le domaine public. L'auteur et la source de chacun sont indiqués dans [`packs/starter/pack.csv`](../packs/starter/pack.csv) et dans `credits.txt` dans votre dossier Starter pack.
- Les fonds des pages de recommandations appartiennent à leurs créateurs et ne sont pas inclus dans WindowSeat.

## Licence

Le code de WindowSeat est publié sous la [licence Apache 2.0](../LICENSE).
