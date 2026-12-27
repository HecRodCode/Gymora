<div align="center">

<img src="docs/images/banner.png" alt="Gymora. Organiza tu gym. Mira cómo avanzas." width="100%">

<p>
<a href="#instalarla"><img alt="Android 7 o más nuevo" src="https://img.shields.io/badge/Android-7%2B-6A1B6E?style=flat-square&logo=android&logoColor=white"></a>
<a href="https://flutter.dev"><img alt="Flutter 3.50 o más nuevo" src="https://img.shields.io/badge/Flutter-3.50%2B-6A1B6E?style=flat-square&logo=flutter&logoColor=white"></a>
<a href="https://supabase.com"><img alt="Supabase" src="https://img.shields.io/badge/Supabase-PostgreSQL-6A1B6E?style=flat-square&logo=supabase&logoColor=white"></a>
<a href="LICENSE"><img alt="Licencia MIT" src="https://img.shields.io/badge/Licencia-MIT-F5C518?style=flat-square"></a>
</p>

<p>
Una app para saber qué hacer en el gym cada día, aprender cómo se hace<br>
y ver con datos si estás avanzando. Gratis, abierta y en español.
</p>

[Pantallas](#pantallas) · [Qué hace](#qué-hace) · [Cómo funciona](#cómo-funciona) · [Instalarla](#instalarla) · [Personalizarla](#personalizarla)

</div>

## Pantallas

<table>
  <tr>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/today.png" alt="Pantalla de Hoy: la rutina que te toca"><br>
      <b>Hoy</b><br>
      <sub>La rutina que te toca</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/workout.png" alt="Pantalla de Entrenamiento: el peso en grande y un toque para marcar"><br>
      <b>Entrenamiento</b><br>
      <sub>Se marca con un toque</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/exercise.png" alt="Pantalla de Ejercicios: cómo se hace, con imágenes"><br>
      <b>Ejercicios</b><br>
      <sub>Cómo se hace, con imágenes</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/warm-up.png" alt="Pantalla de Calentamiento: según los músculos del día"><br>
      <b>Calentamiento</b><br>
      <sub>Según los músculos del día</sub>
    </td>
  </tr>
  <tr>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/calendar.png" alt="Pantalla de Calendario: lo cumplido y lo planeado"><br>
      <b>Calendario</b><br>
      <sub>Lo cumplido y lo planeado</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/weight.png" alt="Pantalla de Peso: tu promedio de cada semana"><br>
      <b>Peso</b><br>
      <sub>Tu promedio de cada semana</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/training.png" alt="Pantalla de Entrenos: días de gym y peso por ejercicio"><br>
      <b>Entrenos</b><br>
      <sub>Días de gym y peso por ejercicio</sub>
    </td>
    <td align="center" valign="top" width="25%">
      <img src="docs/images/photos.png" alt="Pantalla de Fotos: frente, lado y espalda, cada mes"><br>
      <b>Fotos</b><br>
      <sub>La misma pose cada mes</sub>
    </td>
  </tr>
</table>

<div align="center"><sub>Todas las pantallas tienen modo claro y oscuro. Los datos son de ejemplo.</sub></div>

## Qué hace

**Entrenar sin pensar en el teléfono**
- La rutina del día y un calentamiento de unos 8 minutos, con imágenes.
- Cada ejercicio muestra el peso de la última vez y se marca con un toque. También puedes marcar todo al terminar.
- Cuando logras lo mismo varias veces seguidas, el **+** se pone amarillo: es hora de subir de peso.

**Aprender cada ejercicio**
- Imágenes con la posición del cuerpo marcada y el músculo que trabaja en amarillo.
- Varios métodos para el mismo ejercicio: barra, mancuernas, máquina o polea.
- Pasos para hacerlo bien y errores comunes.

**Organizar la semana**
- Rutinas listas de 2, 3 o 4 días, o las tuyas desde cero.
- Un calendario con lo planeado y lo cumplido. Si se te olvidó un día, lo registras después.
- Avisos con lo que te toca hoy, cuándo pesarte y cuándo tomar las fotos. Cada uno se apaga o cambia de hora.

**Ver el progreso**
- Peso corporal con el promedio de cada semana, y peso levantado en cada ejercicio.
- Fotos del mes con silueta, temporizador y sonido, para repetir la misma pose. Se comparan entre meses.
- Las fotos son privadas: no salen en la galería.

**Tuya de verdad**
- Funciona sin internet y se sincroniza después.
- Tus datos quedan en tu propia base de datos, y vuelven al cambiar de teléfono.

## Cómo funciona

Todo se guarda primero en el teléfono. Cuando hay internet, se sincroniza con Supabase.

```mermaid
flowchart LR
    app["Pantallas"] <--> phone[("Teléfono<br>Drift")]
    phone <-->|"cuando hay internet"| tables[("Supabase<br>PostgreSQL")]
    phone <-->|"fotos"| photos[("Supabase<br>Storage privado")]
```

| Parte | Herramienta |
|---|---|
| App | [Flutter](https://flutter.dev) y [Riverpod](https://riverpod.dev) |
| Datos en el teléfono | [Drift](https://drift.simonbinder.eu) (SQLite) |
| Base de datos y login | [Supabase](https://supabase.com) (PostgreSQL y Auth), con Google o un código al correo |
| Fotos | Supabase Storage, en un bucket privado |

Las tablas y las fotos tienen reglas de acceso (RLS): cada usuario solo ve lo suyo.

## Instalarla

La app usa tu propia base de datos: tus entrenos y tus fotos quedan en una cuenta tuya de Supabase. Necesitas [Flutter](https://docs.flutter.dev/get-started/install) 3.50 o más nuevo, Node.js y esa cuenta, que es gratis.

1. **Clona el repo** y descarga las dependencias:

   ```bash
   git clone https://github.com/HecRodCode/Gymora.git
   cd Gymora
   flutter pub get
   ```

2. **Crea un proyecto en Supabase** y sube las tablas y el espacio privado de las fotos. La referencia del proyecto está en su URL:

   ```bash
   npx supabase@3.8.0 login
   npx supabase@3.8.0 link --project-ref TU_REFERENCIA
   npx supabase@3.8.0 db push --remote
   ```

3. **Configura el correo con el código**, en Authentication > Email del panel de Supabase:
   - Activa un SMTP propio. [Resend](https://resend.com/docs/send-with-supabase-smtp) tiene un plan gratis. Sin dominio propio solo envía al correo de tu cuenta de Resend.
   - Pon el código en 6 dígitos, con 600 segundos de duración.
   - En las plantillas *Confirm signup* y *Magic link* pega `supabase/templates/sign_in_code.html`.

4. **Conecta la app.** Copia el ejemplo y pon la URL y la clave pública (`sb_publishable_...`) de tu proyecto:

   ```bash
   cp env/example.json env/dev.json
   ```

5. **Ábrela** en un teléfono conectado, o genera el APK:

   ```bash
   flutter run --dart-define-from-file=env/dev.json
   flutter build apk --release --dart-define-from-file=env/dev.json
   ```

<details>
<summary><b>Firmar el APK con tu clave</b> (recomendado)</summary>

<br>

Sin clave propia, el APK se firma con la de pruebas de tu equipo. Si la pierdes, no podrás actualizar la app sin desinstalarla. Créala una sola vez, fuera del repo:

```bash
keytool -genkeypair -keystore ~/gymora.jks -alias gymora -keyalg RSA -keysize 4096 -validity 18250
```

Después crea `android/key.properties`, que Git ignora:

```properties
storeFile=/ruta/completa/gymora.jks
storePassword=TU_CONTRASEÑA
keyAlias=gymora
keyPassword=TU_CONTRASEÑA
```

Guarda una copia de los dos archivos fuera del computador.

</details>

<details>
<summary><b>Entrar con Google</b> (opcional)</summary>

<br>

Si `GOOGLE_WEB_CLIENT_ID` está vacío, el botón no aparece. Para activarlo:

1. En `android/app/build.gradle.kts` cambia `applicationId` por uno tuyo.
2. En [Google Cloud](https://console.cloud.google.com/auth/clients) crea estos clientes OAuth:
   - **Web**, con la URL de callback que muestra Supabase en Authentication > Providers > Google.
   - **Android**, con tu `applicationId` y la huella SHA-1 de la clave que firma la app. Crea uno para el APK y otro si también usas `flutter run`:

     ```bash
     keytool -list -v -keystore ~/gymora.jks -alias gymora
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
     ```

3. En ese mismo panel de Supabase pon todos los IDs, primero el web, y el secreto del cliente web.
4. Pon el ID del cliente web en `env/dev.json`.

</details>

## Personalizarla

**Desde la app, sin tocar código**
- Tus rutinas y tu semana, en Calendario.
- Cuánto cambia el peso con − y +, cuándo subirlo y si sale el calentamiento, en Tu cuenta > Entrenamiento.
- Qué avisos llegan y a qué hora, en Tu cuenta > Avisos.

**En los archivos**

| Qué | Dónde |
|---|---|
| Las rutinas listas | `assets/routines/plans_es.json` |
| Los ejercicios y sus métodos | `assets/exercises` |
| El calentamiento | `assets/exercises/warm_up_es.json` |
| Las ilustraciones | `tool/exercise_illustrations` |
| Los textos de los avisos | `lib/features/reminders/presentation/reminder_text.dart` |
| Los colores | `lib/core/theme/app_colors.dart` |
| El logo | `lib/core/widgets/app_logo.dart` y `android/app/src/main/res` |

En las rutinas listas, `id` es el del ejercicio en `assets/exercises/families_es.json` y `reps` son segundos si el ejercicio se mide en tiempo. `flutter test` avisa si un ejercicio no existe.

### Agregar un ejercicio

1. Agrégalo a `assets/exercises/catalog.json`, con sus músculos y su equipo.
2. Escribe su guía en `guides_es.json`: pasos, errores comunes y qué mirar en cada imagen.
3. Si es otra forma de hacer uno que ya está, súmalo a sus métodos en `families_es.json`.
4. Crea sus imágenes: agrégalo a `tool/exercise_illustrations/muscles.json` y ejecuta `build.py`.
5. Corre `flutter test test/features/exercises`: avisa si falta una imagen o la guía está incompleta.

Cada archivo está explicado en [assets/exercises](assets/exercises/README.md).

## Créditos

- **Ejercicios:** [free-exercise-db](https://github.com/yuhonas/free-exercise-db), de dominio público. Las guías en español son propias.
- **Ilustraciones:** [Open Exercise Illustrations](https://github.com/hitmanrepo/open-exercise-illustrations) (CC0), con los colores de Gymora y el músculo marcado.
- **Letra:** Barlow Condensed, con licencia [OFL](assets/fonts/BarlowCondensed-OFL.txt).

## Licencia

[MIT](LICENSE). Puedes usarla, cambiarla y hacerla tuya.
