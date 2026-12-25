# WindowSeat

[English](../README.md) · **Español** · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · [Bahasa Indonesia](README.id.md) · [Türkçe](README.tr.md)

> Traducción automática, pendiente de revisión por una persona nativa. La versión en inglés ([README.md](../README.md)) es la original.

**Una vista nueva cada vez.**

WindowSeat da a tu escritorio de Windows un fondo en movimiento (un video corto en bucle, como un tren al atardecer o la nieve cayendo sobre un lago) y lo cambia por ti automáticamente. Cada fondo se muestra una vez antes de que alguno se repita.

> **Estado: desarrollo terminado.** La versión 1 está disponible en [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) y en la [página de versiones](../../../releases). La versión de winget está pendiente de revisión.

---

## Qué necesitas

- Un equipo con **Windows 10 o Windows 11**
- Conexión a internet **solo mientras lo instalas**. Después, todo funciona sin conexión.

WindowSeat usa la aplicación gratuita [Lively Wallpaper](https://github.com/rocksdanister/lively) para reproducir los videos. Si no la tienes, WindowSeat abre su página en [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) para que puedas instalarla.

## Instalar

Elige una forma. Las tres son gratuitas y te dan la misma aplicación.

- **Microsoft Store** (la más fácil): abre WindowSeat en [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) y haz clic en **Obtener**.
- **winget**: abre Terminal y escribe `winget install SaadAgaria.WindowSeat`. *(Pendiente de revisión. Todavía no está disponible.)*
- **Descarga**: obtén **`Windowseat-Setup.exe`** desde la [página de versiones](../../../releases) y haz doble clic en él.
  - Si Windows dice *"Windows protegió su PC"*, haz clic en **Más información** y luego en **Ejecutar de todas formas**. Este aviso aparece con las aplicaciones nuevas que aún no son muy conocidas. Puedes leer todo el código de WindowSeat en esta página.

No necesitas contraseña de administrador.

La primera vez que abres WindowSeat, una pantalla de bienvenida te pregunta dos cosas:

1. **¿Cuándo debe cambiar tu fondo?**
2. **¿Descargar el paquete de fondos inicial?** Es una colección gratuita de fondos de dominio público (el tamaño aparece junto a la casilla). La casilla viene sin marcar: márcala si quieres estos fondos. Si solo quieres usar tus propios videos, déjala vacía.

Haz clic en **Comenzar** y aparecerá tu primer fondo.

## La aplicación WindowSeat

Abre **WindowSeat** desde el menú Inicio. Todo está en un solo lugar:

- **Fondos**: ve todos los fondos de tu carpeta, obtén una vista previa y pon ahora mismo el que te guste.
- **Configuración**: elige cuándo y cómo cambian los fondos.
- **Buscar más fondos**: buenos sitios web y mis propias recomendaciones.
- **Acerca de**: versión, créditos y licencia.

No necesitas dejar la aplicación abierta. Los fondos siguen cambiando después de cerrarla.

## Elige cuándo cambia

En la aplicación, ve a **Configuración** y elige una opción:

| Opción | Qué pasa |
|---|---|
| **Cuando despierto o desbloqueo mi equipo** *(predeterminada)* | Un fondo nuevo cuando enciendes, reactivas o desbloqueas el equipo |
| **Una vez al día** | Un fondo nuevo por día |
| **Cada pocas horas** | Tú eliges cuántas horas |
| **Solo cuando enciendo mi equipo** | Un fondo nuevo solo después de iniciar sesión |
| **Nunca (lo cambio yo)** | Usa **Cambiar fondo ahora** cuando quieras |

Para detener los cambios automáticos durante un tiempo, elige **Nunca (lo cambio yo)**. Cuando quieras volver a activarlos, elige tu opción habitual y haz clic en **Guardar**.

## Añadir o quitar fondos

- **Añadir los tuyos:** haz clic en **Abrir mi carpeta de fondos** en la aplicación y coloca allí archivos de video (`.mp4`, `.webm`). WindowSeat los detecta automáticamente.
- **Quitar uno:** bórralo de esa carpeta.
- **Quitar todos los fondos iniciales:** borra la carpeta **Starter pack**.
- **Obtener los fondos iniciales más tarde:** haz clic en **Descargar fondos iniciales** en la página Fondos de la aplicación.

## Encuentra más fondos

Abre **Buscar más fondos** en la aplicación, o abre estas páginas (en inglés):

- [Mejores sitios web de fondos](wallpaper-sites.md): buenos lugares para descargar fondos animados y cómo mantenerte seguro al hacerlo.
- [Mis recomendaciones](my-recommendations.md): mis fondos animados favoritos, cada uno con un enlace a la página donde puedes descargarlo.

Descarga un video y colócalo en tu carpeta de fondos. Eso es todo.

## Cámbialo ahora mismo

- Haz clic en **Cambiar fondo ahora** en la aplicación o en el menú Inicio, o
- pulsa **Ctrl + Alt + W**.

## Accesibilidad

- Puedes usar todo WindowSeat con el teclado.
- Funciona con el Narrador de Windows y otros lectores de pantalla. Solo se probó con el Narrador.
- Respeta el alto contraste de Windows y admite idiomas de derecha a izquierda. El árabe es el que se probó.
- Tiene 13 idiomas.
- La vista previa del video es solo para mirar. Todo lo que muestra puedes hacerlo desde la lista y los botones.
- Pulsa **Ctrl + Alt + W** desde cualquier lugar para cambiar el fondo.

## Desinstalar

Abre **Configuración → Aplicaciones → Aplicaciones instaladas** de Windows, busca **WindowSeat** y haz clic en **Desinstalar**. WindowSeat quita todo lo que añadió. Lively Wallpaper sigue instalado; puedes quitarlo de la misma forma si quieres.

## Tu privacidad

- WindowSeat **nunca se conecta a internet por su cuenta**. No tiene cuentas, anuncios, seguimiento ni búsqueda de actualizaciones.
- Solo se conecta en un caso, y únicamente si tú aceptas: para descargar el paquete de fondos inicial desde la página de GitHub de este proyecto.
- Al hacer clic en **Obtener Lively Wallpaper** se abre la página de Microsoft Store de Lively en el navegador. WindowSeat no instala Lively por ti.
- El paquete inicial se comprueba con una huella digital (SHA256) antes de descomprimirse. Si no coincide exactamente, se borra, así que solo recibes los archivos que publicamos.
- Tus fondos y tu configuración se quedan en tu equipo.
- Funciona solo con tu cuenta de usuario, nunca como administrador.
- Si lo instalas desde Microsoft Store o winget, estos pueden actualizar WindowSeat por ti. Eso lo hace Microsoft Store o winget, no WindowSeat.
- Lively Wallpaper es otra aplicación con su propia búsqueda de actualizaciones. Consulta [la página de Lively](https://github.com/rocksdanister/lively) para más detalles.

## Preguntas

**¿Hace más lento mi equipo o gasta batería?**
Lively pausa el video cuando hay un juego o una aplicación a pantalla completa abierta, y en los ajustes de Lively puedes hacer que se pause con batería. WindowSeat solo se ejecuta cerca de un segundo cuando cambia el fondo. La aplicación solo se ejecuta mientras la tienes abierta.

**Tengo dos pantallas. ¿Qué pasa?**
Puedes mostrar el mismo fondo en todas las pantallas, o uno distinto en cada una (en Configuración).

**¿Puedo usar mis propias fotos?**
Sí. También funcionan imágenes y GIF, siempre que Lively pueda reproducirlos.

## Colaborar

Se agradecen las traducciones, las sugerencias de fondos y los informes de errores. Consulta [CONTRIBUTING.md](../CONTRIBUTING.md) (en inglés). La forma más fácil de ayudar es revisar la traducción de tu propio idioma.

## Créditos

- Creado por **Saad Agaria**.
- Reproducción de fondos con [Lively Wallpaper](https://github.com/rocksdanister/lively), de rocksdanister.
- Todos los fondos del paquete inicial son de dominio público. El autor y la fuente de cada uno están en [`packs/starter/pack.csv`](../packs/starter/pack.csv) y en `credits.txt` dentro de tu carpeta Starter pack.
- Los fondos de las páginas de recomendaciones pertenecen a sus creadores y no se incluyen en WindowSeat.

## Licencia

El código de WindowSeat se publica bajo la [Licencia Apache 2.0](../LICENSE). Consulta [NOTICE](../NOTICE) para ver los créditos.
