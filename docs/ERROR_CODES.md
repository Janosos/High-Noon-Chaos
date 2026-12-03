# Códigos de Error de Red, Cuenta y Sincronización — High Noon Chaos

Todos los mensajes de error visibles para el jugador muestran únicamente un código estandarizado `HNC-*` (sin exponer nombres de servicios externos, variables de entorno ni trazas internas). Usa esta tabla de referencia para identificar la causa exacta de cada código.

---

## 1. Configuración y Red (`HNC-CFG` / `HNC-NET` / `HNC-REQ`)

| Código | Significado Técnico | Origen | Cómo resolverlo |
| :--- | :--- | :--- | :--- |
| `HNC-CFG-001` | Variables de entorno del servicio en la nube ausentes o con marcador `[SENSITIVE]` en desarrollo local. | `supabase/client.js`, `supabase/server.js`, `lib/services/supabase_ranking_service.dart` | Verifica que `NEXT_PUBLIC_SUPABASE_URL` / `SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY` / `SUPABASE_ANON_KEY` y `SUPABASE_SERVICE_ROLE_KEY` estén definidas en Vercel y en `.env.local`. |
| `HNC-NET-001` | Error de transporte de red, sin conexión a internet o tiempo de espera agotado hacia `/api/*`. | `lib/services/supabase_ranking_service.dart` | Comprueba la conexión a internet del dispositivo o que las funciones Serverless de Vercel estén desplegadas. |
| `HNC-REQ-405` | Método HTTP inválido en un endpoint `/api/*` (por ejemplo `GET` donde se requiere `POST`). | `api/**/*.js` | Usa el verbo HTTP documentado para cada ruta (`POST` en auth/submit/sync, `GET` en leaderboard/me/public-config). |

---

## 2. Autenticación y Registro de `username` (`HNC-AUTH`)

| Código | Significado Técnico | Origen | Cómo resolverlo |
| :--- | :--- | :--- | :--- |
| `HNC-AUTH-001` | Formato de `username` inválido: debe medir entre 3 y 24 caracteres y usar solo letras, números, `.`, `_` o `-`. | `api/auth/register.js`, `supabase/schema.sql`, `lib/services/supabase_ranking_service.dart` | Ingresa un `username` válido de 3 a 24 caracteres sin espacios ni símbolos especiales. |
| `HNC-AUTH-002` | Formato de correo electrónico inválido (o intento de login por `username` sin endpoint de servidor activo). | `api/auth/register.js`, `api/auth/login.js`, `lib/services/supabase_ranking_service.dart` | Ingresa un correo electrónico válido con formato `usuario@dominio.com`. |
| `HNC-AUTH-003` | Contraseña demasiado corta (menos de 6 caracteres). | `api/auth/register.js`, `lib/services/supabase_ranking_service.dart` | Usa una contraseña de al menos 6 caracteres. |
| `HNC-AUTH-004` | **Username duplicado:** ya existe otro jugador registrado con ese mismo `username` (comparación insensible a mayúsculas/minúsculas). | `api/auth/register.js`, `supabase/schema.sql` (`handle_new_user` + `profiles_username_lower_uidx`), `lib/services/supabase_ranking_service.dart` | Elige otro `username` diferente; la base de datos bloquea estrictamente cualquier duplicado. |
| `HNC-AUTH-005` | El correo electrónico ingresado ya está registrado en otra cuenta. | `api/auth/register.js`, `lib/services/supabase_ranking_service.dart` | Inicia sesión con ese correo en la pestaña **Iniciar Sesión** o usa otro correo. |
| `HNC-AUTH-006` | Credenciales incorrectas (correo/`username` inexistente o contraseña errónea). | `api/auth/login.js`, `lib/services/supabase_ranking_service.dart` | Verifica que el correo/`username` y la contraseña sean correctos. |
| `HNC-AUTH-007` | Sesión expirada, inválida o ausente al consultar `/api/auth/me` o sincronizar datos. | `api/auth/me.js`, `lib/services/supabase_ranking_service.dart` | Cierra sesión y vuelve a iniciar sesión para renovar el token de acceso. |
| `HNC-AUTH-008` | Campos vacíos al intentar iniciar sesión (falta identificador o contraseña). | `api/auth/login.js`, `lib/services/supabase_ranking_service.dart` | Completa tanto el campo de correo/`username` como la contraseña. |
| `HNC-AUTH-500` | Error interno inesperado durante el alta o inicio de sesión en el servidor. | `api/auth/register.js`, `api/auth/login.js`, `api/auth/me.js` | Revisa que `supabase/schema.sql` haya sido ejecutado en la base de datos y revisa los logs de funciones en Vercel. |

---

## 3. Guardado Multiplataforma y Estadísticas de Partida (`HNC-RUN` / `HNC-SAVE` / `HNC-RANK`)

| Código | Significado Técnico | Origen | Cómo resolverlo |
| :--- | :--- | :--- | :--- |
| `HNC-RUN-001` | Intento de enviar estadísticas de fin de partida (`/api/runs/submit`) sin sesión autenticada válida. | `api/runs/submit.js` | Inicia sesión antes de jugar o desde la pantalla de fin de partida. |
| `HNC-RUN-500` | Error de escritura en servidor al insertar en `public.match_runs` o actualizar `public.profiles`. | `api/runs/submit.js` | Verifica que `supabase/schema.sql` esté aplicado (tablas `profiles`, `match_runs` y función `record_verified_run`) y que `SUPABASE_SERVICE_ROLE_KEY` sea válida. |
| `HNC-SAVE-001` | Intento de pulsar **Guardar Progreso** (`/api/progress/sync`) sin sesión iniciada. | `api/progress/sync.js`, `lib/services/supabase_ranking_service.dart` | Inicia sesión en **Cuenta** antes de guardar progreso en la nube. |
| `HNC-SAVE-500` | Error interno al guardar el JSON multiplataforma (`cloud_save_data`) en `public.profiles`. | `api/progress/sync.js` | Ejecuta la última versión de `supabase/schema.sql` para asegurar que exista la columna `cloud_save_data jsonb` y `total_coins bigint`. |
| `HNC-RANK-500` | Error al consultar el Top 50 del Ranking Global (`/api/leaderboard`). | `api/leaderboard.js`, `lib/services/supabase_ranking_service.dart` | Confirma que la tabla `public.profiles` y su política RLS de lectura pública (`SELECT`) estén creadas con `supabase/schema.sql`. |
