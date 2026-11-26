**Español** · [English](README.en.md) · [Caso de estudio en el portafolio](https://cristobal-nanjari.vercel.app/projects/collectibles-app) · [Descargar APK (Releases)](https://github.com/cristobal-nan/laminitas-tracker/releases)

# Laminitas Tracker (`album_tracker`)

Aplicación móvil **offline** desarrollada en **Flutter y Dart** para gestionar las **980 láminas** del álbum **FIFA World Cup 2026** (48 selecciones + FWC), sin servidores externos ni cuentas de usuario obligatorias. Nace para resolver fricciones reales del intercambio presencial entre coleccionistas (listas inconsistentes en WhatsApp, láminas reservadas, reemplazos del *Update Set* y personas que usan distintas apps).

Además del control clásico de colección, incorpora un **protocolo binario de interoperabilidad QR**, un **motor de reglas para el Set de Actualización** (118 jugadores no convocados), soporte para variantes doradas y reservas granulares por lámina, comparador de listas de WhatsApp, control financiero de gastos y respaldo portable en texto (`LAMINITAS_BACKUP_V5`).

**Versión actual:** `1.9.0+138` · **Plataforma:** Android (probada y publicada; iOS no validado) · **Descarga:** [APK v1.9.0 en GitHub Releases](https://github.com/cristobal-nan/laminitas-tracker/releases/tag/v1.9.0)

---

## Vistas de la aplicación

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/01-dashboard.jpg" width="210" alt="Dashboard de progreso total, láminas únicas, faltantes, repetidas y eficiencia" />
      <br />
      <sub><strong>Dashboard:</strong> progreso global, repetidas, eficiencia y avance por grupos.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/02-album.jpg" width="210" alt="Vista del álbum con banderas de acceso rápido y estados de cuarentena" />
      <br />
      <sub><strong>Álbum:</strong> selector rápido por banderas, estados de pegado y alertas de cuarentena.</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/03-update-set.jpg" width="210" alt="Seguimiento del Set de Actualización para los 118 jugadores reemplazados" />
      <br />
      <sub><strong>Set de Actualización:</strong> control de los 118 reemplazos oficiales y copias en espera.</sub>
    </td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/04-qr-exchange.jpg" width="220" alt="Generador de intercambio mediante código QR, intercambio libre y comparador por texto" />
      <br />
      <sub><strong>Intercambio QR y texto:</strong> payload binario interoperable, escaneo por cámara/galería y cruce de listas.</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/05-expenses.jpg" width="220" alt="Control de gastos con gasto neto, bruto, ingresos y costo promedio por lámina nueva" />
      <br />
      <sub><strong>Control de gastos:</strong> gasto neto/bruto, ventas, costo por sobre y costo real por lámina nueva.</sub>
    </td>
  </tr>
</table>

---

## Características principales

- **Catálogo completo offline (980 láminas):** 48 selecciones ordenadas por grupos + sección `FWC`, persistido localmente en **5 cajas Hive** (`teams_box`, `stickers_box`, `settings_box`, `transactions_box`, `swap_transactions_box`) con migraciones idempotentes al inicio.
- **Interoperabilidad QR cross-app:** genera y escanea QRs de inventario (`⋋~...`) y de transacción (`;⋋~...`) compatibles con *Figuritas App* (implementación independiente, sin afiliación ni garantía de compatibilidad con versiones futuras de aplicaciones de terceros), tanto con la cámara (`mobile_scanner`) como importando capturas desde la galería (`image_picker`).
- **Motor de reglas del Set de Actualización (118 reemplazos):** soporta 4 modos configurables (`none`, `quarantine`, `quarantineSimple`, `exclusion`) mediante [`UpdateSetData`](lib/services/update_set_data.dart), alertando antes de pegar láminas de jugadores no convocados y recalculando automáticamente faltantes, repetidas y elegibilidad de intercambio.
- **Variantes doradas y reservas granulares:** manejo independiente de copias doradas (`goldCount` para lámina #13 / modo promocional) y banderas por lámina (`isNotPastedYet`, `isExchangeableWhenNotPasted`, `isNotToExchange`, `wantsExtraCopy`) para proteger láminas reservadas al exportar o intercambiar.
- **Comparador de listas de texto (WhatsApp):** analiza listas de texto plano para cruzar automáticamente qué láminas puedes entregar y cuáles te pueden dar.
- **Control financiero del coleccionista:** registra compras de sobres, láminas sueltas y ventas; calcula gasto bruto, ingresos, gasto neto y costo promedio por sobre, por lámina y por lámina nueva.
- **Respaldo portable sin nube (`LAMINITAS_BACKUP_V5`):** serializa perfil, configuración, inventario completo, banderas y transacciones en una cadena compacta exportable e importable manualmente.

---

## Protocolo binario de interoperabilidad QR

Implementado en [`lib/services/export_service.dart`](lib/services/export_service.dart):

1. Mapea las 980 láminas a índices fijos (`FWC` + 48 selecciones en orden canónico de 20 láminas cada una) dentro de **dos bitsets de 125 bytes** (1.000 bits): uno de **faltantes** (`inventoryBytes`) y otro de **repetidas disponibles** (`duplicatesBytes`, descontando copias bloqueadas o en cuarentena).
2. Comprime cada bitset con **GZIP** y limpia los bytes `MTIME` (posiciones `4..7` a `0`) para producir *payloads* deterministas.
3. Codifica ambos bloques en **Base64** y los concatena con prefijo de perfil (`⋋~<inv>;<dup>`) o de transacción (`;⋋~<recibir>;<entregar>`), manteniendo un QR compacto y fácil de escanear en pantalla.

---

## Stack tecnológico y versiones

| Categoría | Tecnología / Paquete | Versión (`pubspec.yaml`) |
| :--- | :--- | :--- |
| Framework y lenguaje | Flutter · Dart SDK | `^3.7.2` |
| Gestión de estado | `flutter_riverpod` | `^2.6.1` |
| Persistencia local | `hive` · `hive_flutter` | `^2.2.3` · `^1.1.0` |
| Enrutamiento | `go_router` | `^14.7.2` |
| QR y escaneo | `qr_flutter` · `mobile_scanner` · `image_picker` | `^4.1.0` · `^7.2.0` · `^1.2.1` |
| UI y calidad | Material Design (tema oscuro Slate/Indigo) · `flutter_lints` · `flutter_test` | `^5.0.0` |

---

## Arquitectura y estructura de carpetas

```text
.
├── android/                           # Configuración Android (compileSdk 36, minSdk 23)
├── docs/screenshots/                  # Capturas de pantalla para documentación
├── lib/
│   ├── main.dart                      # Inicialización de Hive y ProviderScope
│   ├── models/                        # Sticker (reglas contextuales), Team, Transaction, SwapTransaction
│   ├── providers/
│   │   └── sticker_provider.dart      # Estado reactivo centralizado con Riverpod
│   ├── screens/                       # Dashboard, Álbum, Gastos, Intercambio, Cuarentena, Escáner y Perfil
│   ├── services/
│   │   ├── storage_service.dart       # 5 cajas Hive, seed inicial y migraciones versionadas
│   │   ├── export_service.dart        # Bitsets QR GZIP+Base64, comparador de texto y backup V5
│   │   ├── mock_data.dart             # Catálogo base de 980 láminas y 48 selecciones + FWC
│   │   └── update_set_data.dart       # Mapa oficial de 118 reemplazos y enum UpdateSetMode
│   └── theme/
│       └── app_theme.dart             # Paleta oscura Slate/Indigo y colores semánticos
├── test/
│   ├── business_logic_test.dart       # Pruebas unitarias de reglas de cuarentena, backup y cruce
│   └── widget_test.dart               # Verificación base de compilación de pruebas
└── pubspec.yaml
```

---

## Requisitos, ejecución y pruebas

### Requisitos
- **Flutter** estable con **Dart SDK `^3.7.2`**
- **Android SDK** (`minSdk 23` / `compileSdk 36`). *Nota: la aplicación ha sido compilada y probada únicamente en Android; iOS no ha sido validado.*

### Instalación y ejecución local

```bash
git clone https://github.com/cristobal-nan/laminitas-tracker.git
cd laminitas-tracker
flutter pub get
flutter run
```

### Validación y compilación

```bash
flutter test                  # Suite de pruebas unitarias (5/5 aprobadas al 26-11-2026)
flutter analyze               # Análisis estático Dart/Flutter
flutter build apk --release   # Genera APK de Android (firma debug por defecto en build.gradle.kts)
```

> Nota: [`android/app/build.gradle.kts`](android/app/build.gradle.kts) utiliza firma `debug` por defecto para facilitar pruebas locales. Para distribución en tiendas, configura tu propio `key.properties` (ignorado por `android/.gitignore`).

---

## Autor y licencias

- **Autor:** **Cristóbal Nanjarí** — [Portafolio](https://cristobal-nanjari.vercel.app/) · [Caso de estudio](https://cristobal-nanjari.vercel.app/projects/collectibles-app) · [GitHub](https://github.com/cristobal-nan)
- **Licencia:** todos los derechos reservados por el autor mientras no se agregue un archivo `LICENSE` al repositorio (publicado para revisión de portafolio). Este es un proyecto independiente sin afiliación oficial con FIFA ni Panini.
