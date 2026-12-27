# Gymora

App móvil en Flutter para organizar tus entrenamientos y ver con datos si estás avanzando.

Es un proyecto personal y abierto: puedes clonarlo, usarlo con tu propia base de datos y adaptarlo a tu gusto. Por ahora funciona en Android y en español.

## Puntos clave

1. **Seguimiento del entrenamiento:** un calendario con los días que vas al gym, qué haces cada día y cómo se hace.
2. **Progreso físico:** tu peso y tu avance mes a mes con fotos.
3. **Fácil de usar:** una app ordenada, con gráficas de barras para ver la información de forma visual.

## Pantallas

### Hoy
- Rutina del día, según tu semana, con sus ejercicios antes de empezar.
- Calentamiento de unos 8 minutos, con imágenes y según los músculos del día. No hay nada que marcar.
- Cada ejercicio muestra en grande el peso de la última vez, con − y + para cambiarlo, y se marca con un toque. También puedes marcar todo al terminar.
- Cuando logras lo mismo dos veces seguidas, el + se pone amarillo: es hora de subir de peso.
- Si las series fueron distintas, se anotan una por una.

### Calendario
- Rutinas propias, desde cero o a partir de unas ya listas de 2, 3 o 4 días.
- Planear los días de entrenamiento de la semana, una vez o para los próximos meses.
- Ver cuáles cumpliste y qué hiciste en cada uno.
- Registrar después un día que se te olvidó.

### Progreso
- Peso corporal, anotado una o dos veces por semana, en condiciones parecidas. La gráfica muestra el promedio.
- Fotos cada mes (frente, lado y espalda), tomadas desde la app. Una silueta, o la foto del mes anterior, ayuda a repetir la pose, y el temporizador toma las tres seguidas con sonido.
- La fecha de cada foto se guarda sola. No se suben de la galería ni aparecen en ella.
- Comparación entre dos meses.
- Gráficas de barras: días cumplidos y peso levantado por ejercicio.

### Ejercicios
- Imágenes en orden, con la posición del cuerpo marcada.
- Varios métodos para cada uno: barra, mancuernas, máquina o polea.
- Pasos para hacerlo bien y errores comunes.
- Músculos que trabaja.

### Tu cuenta
- Modo claro u oscuro con un toque, o el mismo del teléfono.
- Ajustes de entrenamiento según lo que hay en tu gym.
- Los ajustes se guardan en tu cuenta y vuelven al cambiar de teléfono.

### Avisos
- Antes de ir al gym, con la rutina del día, y después si se te olvidó marcarla.
- Cuándo pesarte, tomar las fotos del mes y planear la semana.
- Los programa el teléfono, sin internet. No llegan si ya lo hiciste, y cada uno se apaga o cambia de hora en Tu cuenta > Avisos.

## Tecnologías

| Parte | Herramienta |
|---|---|
| App móvil | Flutter |
| Datos en el teléfono | Drift (SQLite), para usarla sin conexión |
| Base de datos y login | Supabase (PostgreSQL y Auth) |
| Fotos | Supabase Storage, en un bucket privado |
| Catálogo de ejercicios | [free-exercise-db](https://github.com/yuhonas/free-exercise-db) (dominio público), con guías propias en español |
| Ilustraciones | [Open Exercise Illustrations](https://github.com/hitmanrepo/open-exercise-illustrations) (CC0), con los colores de Gymora y el músculo marcado |

Las tablas llevan RLS para que cada usuario vea solo sus datos. Las fotos tienen sus propias políticas de acceso en Storage.

## Instalarla con tus datos

Necesitas [Flutter](https://docs.flutter.dev/get-started/install) 3.50 o más nuevo, Node.js y una cuenta gratis de [Supabase](https://supabase.com).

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

### Firmar el APK con tu clave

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

### Entrar con Google (opcional)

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

## Personalizarla

| Qué | Dónde |
|---|---|
| Tus rutinas y tu semana | En la app, sin tocar código: Calendario |
| Las rutinas listas | `assets/routines/plans_es.json` |
| Los ejercicios y sus métodos | `assets/exercises`, explicado en su [README](assets/exercises/README.md) |
| El calentamiento | `assets/exercises/warm_up_es.json` |
| Cuándo subir de peso, cuánto cambia con − y +, y si sale el calentamiento | En la app: Tu cuenta > Entrenamiento. Los valores automáticos están en `lib/features/workouts/domain/weight_steps.dart` |
| Las figuras y los músculos marcados | `tool/exercise_illustrations` |
| Las figuras y siluetas de las fotos | `tool/exercise_illustrations/poses.py` |
| Las horas de los avisos | En la app: Tu cuenta > Avisos. Las iniciales están en `lib/features/reminders/domain/reminder_settings.dart` |
| Los textos de los avisos | `lib/features/reminders/presentation/reminder_text.dart` |
| Los colores | `lib/core/theme/app_colors.dart` |
| El fondo de las figuras | `NEUTRAL` en `tool/exercise_illustrations/build.py`, igual a las tarjetas del modo oscuro |
| El logo | `lib/core/widgets/app_logo.dart` y `android/app/src/main/res` |

En las rutinas listas, `id` es el del ejercicio en `assets/exercises/families_es.json` y `reps` son segundos si el ejercicio se mide en tiempo. `flutter test` avisa si un ejercicio no existe.

## Desarrollo

```bash
flutter analyze
flutter test
dart run build_runner build   # al cambiar las tablas de lib/core/database
npx supabase@3.8.0 start      # Supabase local, necesita Docker
npx supabase@3.8.0 test db    # permisos de las tablas y las fotos
```

## Primera versión

Está lista cuando se pueda:

- [x] Planear la semana.
- [x] Crear rutinas y ver cómo se hace cada ejercicio.
- [x] Registrar un entrenamiento completo.
- [x] Anotar el peso corporal.
- [x] Tomar las fotos del mes y compararlas.
- [x] Ver las gráficas.

## Para después

- Modelo 3D con los músculos.
- Coach con IA.
- Registro de comida y proteína.

## Licencia

El código tiene licencia [MIT](LICENSE). La letra Barlow Condensed tiene la suya, la [OFL](assets/fonts/BarlowCondensed-OFL.txt).
