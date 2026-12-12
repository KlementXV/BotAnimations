# BotAnimations

[![CI](https://github.com/KlementXV/BotAnimations/actions/workflows/ci.yml/badge.svg)](https://github.com/KlementXV/BotAnimations/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Swift 6](https://img.shields.io/badge/Swift-6-orange.svg)
![iOS 17+ | macOS 14+](https://img.shields.io/badge/platforms-iOS%2017%2B%20%7C%20macOS%2014%2B-lightgrey.svg)

BotAnimations est un package SwiftUI pour ajouter des mascottes animées à une application iOS 17+ ou macOS 14+. Les silhouettes et les expressions sont dessinées à l’exécution, sans dépendance externe.

## Essayer la démo

Ouvrez `Demo/BotAnimationsDemo.xcodeproj` dans Xcode, choisissez le schéma `BotAnimationsDemo`, puis lancez-le sur **My Mac** ou sur un simulateur iOS. Les onglets **Mouvement**, **Style** et **Yeux** permettent de combiner les réglages et de voir le résultat sur la mascotte. **Copier le code** exporte une vue SwiftUI avec le style, le mouvement et l’expression sélectionnés.

## Intégrer le package

Dans votre projet Xcode, choisissez **File → Add Package Dependencies**, collez l’adresse `https://github.com/KlementXV/BotAnimations`, puis ajoutez le produit `BotAnimations` à la cible de votre application. Le package utilise Swift 6.

Avec Swift Package Manager, ajoutez la dépendance dans `Package.swift` :

```swift
.package(url: "https://github.com/KlementXV/BotAnimations", branch: "main")
```

```swift
import BotAnimations
import SwiftUI

struct AssistantMascot: View {
    let isSpeaking: Bool
    let speechLevel: Double  // De 0 à 1

    var body: some View {
        BotView(
            style: .orbit,
            state: isSpeaking ? .speaking : .listening,
            gaze: BotGaze(x: 0.35, y: -0.15),
            intensity: speechLevel
        )
        .frame(width: 160, height: 160)
        .accessibilityLabel("Assistant")
    }
}
```

| État | Mouvement |
| --- | --- |
| `.idle` | Respiration et clignements |
| `.listening` | Inclinaison attentive et yeux ouverts |
| `.thinking` | Regard qui cherche vers le haut et sur les côtés |
| `.speaking` | Pulsations du corps réglées par `intensity` |
| `.reading` | Regard baissé qui balaie les lignes de gauche à droite, puis revient à la ligne suivante |
| `.happy` | Rebond joyeux |
| `.sad` | Corps affaissé, regard baissé et longs soupirs |
| `.surprised` | Sursaut à l’entrée dans l’état, puis corps étiré et yeux grands ouverts |
| `.resting` | Yeux fermés et respiration lente |
| `.loading` | La mascotte se contracte en un point au milieu de trois points animés |

`BotGaze` accepte des axes de `-1` à `1`. Les valeurs positives pointent vers la droite et vers le bas. Une cible explicite prend la main sur le regard spontané, y compris avec `.center`. Passez `nil` à la fin du suivi pour retrouver le regard de l’état en cours. L’application pilote `state`, `gaze` et `intensity` à partir de ses propres événements ou niveaux audio. `BotView` interpole les changements d’état, d’expression et de regard. Les poses fixes sont disponibles avec `isAnimated: false` et s’activent automatiquement avec le réglage système **Réduire les animations**.

## Régler la mobilité au repos

`idleMotion` est une valeur `Double` de `0.0` à `1.0`. À `0.0`, la respiration, les inclinaisons et le regard spontanés s’arrêtent dans les états `.idle` et `.resting`. `0.5` est la valeur par défaut et `1.0` accentue ces mouvements. Le curseur **Mouvement → Mobilité au repos** permet d’essayer les valeurs intermédiaires dans Bot Studio.

```swift
BotView(style: .orbit, state: .idle, idleMotion: 0.25)
```

À `0.0`, l’app peut toujours diriger le regard et déclencher des gestes ponctuels. Le réglage système **Réduire les animations** prend le dessus sur la mobilité.

## Régler la vitesse des clignements

`blinkSpeed` règle la vitesse des clignements automatiques indépendamment de `idleMotion`. `0.0` les désactive, `1.0` correspond au rythme par défaut et `2.0` joue deux fois plus vite. Le curseur **Yeux → Vitesse du clignement** accepte toute valeur intermédiaire.

```swift
BotView(style: .orbit, state: .idle, idleMotion: 0, blinkSpeed: 0.75)
```

## Figer la mascotte

`isFrozen` conserve la dernière pose affichée, y compris les yeux, le regard et les points de chargement, et arrête le `TimelineView` qui fournit les images d’animation. Avec `isFrozen: true` dès la création, la mascotte démarre en pose statique. En désactivant le mode figé, la mascotte rejoint les réglages et l’état courants. Les gestes ponctuels se déclenchent quand la mascotte est active.

```swift
BotView(style: .orbit, state: .loading, isFrozen: isSavingEnergy)
```

Dans Bot Studio, le réglage est disponible sous **Mouvement → Mode figé**.

## Afficher un chargement

Passez `.loading` pendant l’attente, puis revenez à l’état souhaité. La mascotte fait un petit saut et pivote sur place vers la droite. Elle passe de profil puis de dos avant de revenir de face et d’atterrir sous la forme du point central. Les points reprennent sa couleur ou son dégradé. La vue conserve son cadre pendant la transition. Avec **Réduire les animations**, les trois points restent fixes.

Quand le chargement se termine, les points se rejoignent. La silhouette se reforme avec un léger pivot vers la droite. Les yeux s’ouvrent pendant que la mascotte revient de face.

```swift
struct RequestMascot: View {
    let isLoading: Bool

    var body: some View {
        BotView(style: .orbit, state: isLoading ? .loading : .idle)
            .frame(width: 120, height: 120)
    }
}
```

## Déclencher un geste du corps

L’onglet **Mouvement** de Bot Studio propose le saut sur place (`.jump`), le saut avec rotation (`.spinningJump`), le salto arrière (`.salto`), le saut avec double rotation (`.doubleSpin`), le hochement (`.nod`), le signe « non » (`.shakeHead`), le salut (`.greet`) et la célébration (`.celebrate`).

Dans votre app, créez un `BotBodyAction` à chaque déclenchement. Le geste se joue une fois puis laisse la mascotte reprendre le mouvement en cours. Les gestes sont suspendus pendant le chargement et quand **Réduire les animations** est actif.

```swift
struct JumpingMascot: View {
    @State private var bodyAction: BotBodyAction?

    var body: some View {
        VStack {
            BotView(style: .orbit, state: .listening, bodyAction: bodyAction)
                .frame(width: 160, height: 160)

            Button("Saut sur place") { bodyAction = BotBodyAction(.jump) }
            Button("Saut avec rotation") { bodyAction = BotBodyAction(.spinningJump) }
        }
    }
}
```

Dans Bot Studio, sélectionnez un geste du corps ou des yeux pour l’examiner sur une pose fixe. L’aperçu permet de le lire au ralenti, de le mettre en pause ou de choisir un instant avec le curseur. Dans SwiftUI, `animationPreview: BotAnimationPreview(elapsed: 0.25)` affiche le quart de seconde d’un geste fourni à `BotView`. La propriété `duration` indique sa durée en secondes.

## Dessiner une mascotte

Utilisez un des styles intégrés (`.orbit`, `.pebble`, `.spark`, `.droplet`) ou créez le vôtre. Le corps accepte une couleur unie ou un dégradé linéaire en degrés. Un dégradé à `0°` va de gauche à droite et un dégradé à `90°` de haut en bas.

Les modèles **Dôme** (`.dome`), **Double dôme** (`.doubleDome`), **Haricot** (`.bean`) et **Rosace** (`.rosette`) sont disponibles dans la galerie de Bot Studio et dans `BotStyle`. Leurs contours sont aussi utilisables séparément dans `BotSilhouette`. Les deux dômes reprennent le motif de l’arche. [Les Buddies de Murmur](https://github.com/getumbrel/murmur/blob/master/docs/DESIGN.md#buddy)

Le modèle **Fantôme** (`.ghost`) est proposé aux mêmes endroits.

**Balise** (`.beacon`), **Pousse** (`.sprout`) et **Houppette** (`.tuft`) forment une famille inspirée des Buddies. Ils partagent un corps en arche, deux petits pieds, des yeux en capsule et un éclairage doux. Bot Studio les présente dans **Mascottes inspirées de Murmur**. [Les Buddies de Murmur](https://github.com/getumbrel/murmur/blob/master/docs/DESIGN.md#buddy)

Les silhouettes proposées comprennent aussi `.heart`, `.cloud`, `.roundedRectangle(cornerRadius:)` et `.polygon(sides:rounding:)`. Le rayon du rectangle va de `0` à `0.5` du plus petit côté et le polygone accepte de 3 à 16 côtés. La superellipse (`.superellipse(exponent:)`) évolue de l’ovale au carré doux avec un exposant de 2 à 8. L’étoile (`.star(points:innerRadius:)`) accepte de 3 à 12 branches et un rayon intérieur de `0.4` à `0.85` du rayon extérieur. Pour un dessin libre, fournissez une fermeture `BotSilhouette { rect in … }` qui renvoie un `Path` dans le rectangle reçu.

Les yeux peuvent être en capsule, ronds, ovales, carrés arrondis ou en losange. L’espacement, les dimensions et le décalage vertical s’expriment en fractions de la taille du corps. Lorsqu’on omet `eyeVerticalOffset`, le style reprend la hauteur recommandée par la silhouette. Le placement s’ajuste pour garder les deux yeux ensemble si le regard ou leurs dimensions les rapprochent du contour. Le Studio permet de régler leur largeur, leur hauteur et leur position verticale.

Pour donner des ailes à une mascotte, ajoutez `wings: .feathered` ou `wings: .butterfly` à la silhouette de votre choix. Le Studio permet de régler le type d’ailes, leur taille et leur point d’attache. Les ailes reprennent le remplissage du corps lorsque leur couleur est omise et se replient pendant le passage aux points de chargement.

```swift
import BotAnimations
import SwiftUI

let customStyle = BotStyle(
    silhouette: .polygon(sides: 6, rounding: 0.25),
    bodyFill: .linearGradient(start: .pink, end: .purple, angle: 45),
    eyeColor: .white,
    eyeSpacing: 0.25,
    eyeWidth: 0.13,
    eyeHeight: 0.20,
    eyeShape: .oval
)
```

Les appels existants qui utilisent `bodyColor` restent valides. Attribuer une valeur à `style.bodyColor` applique une couleur unie. `style.bodyFill` permet de changer le dégradé.

## Animer les yeux

Le paramètre `expression` permet de combiner n’importe quel mouvement du corps avec un regard neutre, joyeux, surpris, sceptique, concentré, somnolent ou triste. `.automatic` reprend l’expression associée au mouvement.

Pour un geste ponctuel, transmettez un `BotEyeAction`. Créez une nouvelle action à chaque déclenchement pour rejouer le même geste. Les gestes disponibles sont le clignement simple ou double, le clin d’œil de chaque côté (vu de face), le regard qui explore et les yeux levés au ciel. Un nouveau geste part de la pose visible. Les yeux retrouvent ensuite l’expression et le regard en cours.

```swift
struct ThinkingMascot: View {
    @State private var eyeAction: BotEyeAction?

    var body: some View {
        VStack {
            BotView(
                style: customStyle,
                state: .thinking,
                expression: .skeptical,
                eyeAction: eyeAction
            )
            .frame(width: 160, height: 160)

            Button("Clin d’œil gauche") {
                eyeAction = BotEyeAction(.winkLeft)
            }
        }
    }
}
```

Les expressions restent visibles avec **Réduire les animations**. Les gestes ponctuels sont suspendus lorsque ce réglage est actif ou lorsque `isAnimated` vaut `false`.

Pour les tests du moteur, exécutez `swift test` à la racine du package.

## Développement

```bash
swift test
```

La démo se trouve dans `Demo/BotAnimationsDemo.xcodeproj` et utilise le package local. L’intégration continue lance les tests et compile la démo pour le simulateur iOS à chaque push et pull request.

## Crédits

Les mascottes Balise, Pousse, Houppette et les modèles en arche s’inspirent des [Buddies de Murmur](https://github.com/getumbrel/murmur/blob/master/docs/DESIGN.md#buddy) (licence MIT).

## Licence

BotAnimations est distribué sous licence MIT. Voir [LICENSE](LICENSE).
