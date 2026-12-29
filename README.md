# Día de Monte: app móvil

App para reservar jornadas en fincas cinegéticas. El cliente busca una finca y reserva; quien organiza responde a las reservas y pasa lista desde el móvil.

- [API](https://github.com/PedritoSerrano/dia-de-monte-api) (Laravel), necesaria para que funcione
- [Web](https://github.com/PedritoSerrano/dia-de-monte-web) (Angular)

![Explorar por jornadas, la próxima reserva, peticiones por responder, ficha de finca y perfil](docs/pantallas.jpg)

**Tecnologías:** Flutter 3.38, BLoC, Dio, flutter_secure_storage, flutter_map.

## Qué incluye

- Búsqueda de fincas por texto, tipo de jornada, provincia, especie, precio y superficie, en lista o en el mapa.
- Ficha con las próximas jornadas y sus plazas libres, mapa topográfico, servicios, normas y reseñas.
- Botón para preguntar por WhatsApp al organizador, si ha puesto su número.
- Reserva sobre un calendario que marca las jornadas abiertas. También se puede pedir otro día.
- Reservas propias con calendario, datos de los asistentes, cómo pagar, puesto y cancelación.
- Pestaña **Organizar** para quien tiene fincas: responder reservas, apuntar las de teléfono, anotar cobros y crear, editar o cancelar jornadas.
- Lista de asistentes con sorteo de puestos. La última vista queda guardada y cifrada en el móvil, para abrirla sin cobertura.
- Publicación de fincas en seis pasos, con fotos y su punto en el mapa, y opción de desactivarlas.
- Sesión guardada en el almacén seguro del dispositivo, que se conserva aunque falle la conexión.

## Puesta en marcha

Necesitas Flutter 3.38 y la [API en marcha](https://github.com/PedritoSerrano/dia-de-monte-api#instalación).

```bash
git clone https://github.com/PedritoSerrano/dia-de-monte-app.git
cd dia-de-monte-app/dia_de_monte
flutter pub get
flutter run
```

Por defecto se conecta a `http://10.0.2.2:8000/api`, que es tu ordenador visto desde el emulador de Android. Para otra dirección:

```bash
flutter run --dart-define=API_URL=http://192.168.1.20:8000/api
```

Con un móvil real, arranca la API con `php artisan serve --host=0.0.0.0` y usa la IP de tu ordenador. `WEB_URL` indica dónde está la web, para enlazar las condiciones y la política de privacidad. La versión definitiva solo admite direcciones HTTPS:

```bash
flutter build apk --release --dart-define=API_URL=https://mi-api.example.com/api --dart-define=WEB_URL=https://mi-web.example.com
```

## Organización

```
lib/
  core/       modelos, llamadas a la API, sesión y formatos
  features/
    bloc/     estado de cada pantalla
    ui/       pantallas y widgets
test/         sesión, fincas, filtros, reservas, organización y formatos
```

## Tests

```bash
flutter analyze
flutter test
```

GitHub Actions los pasa en cada cambio y deja el APK descargable en cada ejecución.

## Publicar la versión web en GitHub Pages

1. En **Settings > Pages**, elige **GitHub Actions** como origen.
2. En **Settings > Secrets and variables > Actions > Variables**, crea `API_URL` con la dirección de la API, terminada en `/api`.
3. Lanza el flujo **Publicar demo** o sube un cambio a `main`.

## Créditos

Mapas del [Instituto Geográfico Nacional](https://www.ign.es) (CC BY 4.0). Fotos de Wikimedia Commons: los autores están en Perfil. Letra Instrument Sans (OFL) e iconos Phosphor (MIT), con sus licencias en `assets/fonts`.

## Autor

Pedro Serrano Romero
