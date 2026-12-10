# Inventario Tienda

App Android hecha con Flutter para **vender en una tienda de ropa sin tener que memorizarlo todo**. Registras
cada prenda con foto, precio, colores, tallas y stock. Cuando un cliente pregunta por algo, el buscador lo
encuentra en un segundo.

## El problema

En una tienda de ropa hay cientos de prendas, cada una con su precio, sus colores y sus tallas. Un vendedor
nuevo tarda semanas en memorizarlo todo, y mientras tanto atiende lento y pregunta a cada rato. Esta app es
un **catálogo de bolsillo para el mostrador**: el vendedor escribe "falda roja" y en un segundo ve la foto, el
precio y cuántas quedan de cada talla. Así puede atender desde el primer día.

**Está en uso en una tienda de ropa real**, en una tablet Redmi Pad 2. Las capturas de abajo son de esa tablet,
con el inventario de verdad.

El diseño es **Liquid Glass** oscuro, pensado para una tablet que pasa encendida todo el día en el mostrador.
La app funciona **sin internet**: todo se guarda en la tablet con SQLite.

![Categoría Faldas con fotos, precios y stock](docs/capturas/tablet/02_faldas.jpg)

| Inicio con categorías | Ficha con stock por talla y color |
|---|---|
| ![Inicio](docs/capturas/tablet/01_inicio.jpg) | ![Ficha](docs/capturas/tablet/03_ficha.jpg) |

| Buscar "falda roja" | Buscar solo por color |
|---|---|
| ![Buscador con dos palabras](docs/capturas/tablet/04_buscador.jpg) | ![Buscador por color](docs/capturas/tablet/05_buscar_color.jpg) |

Con datos de ejemplo (modo `DEMO=true` en el emulador):

| Registrar prenda | Ventas del día |
|---|---|
| ![Nueva prenda](docs/capturas/08_nueva_stock.png) | ![Ventas](docs/capturas/17_ventas_hoy.png) |

## Qué hace

- **Buscador con varias palabras.** "falda roja 8" encuentra la falda roja talla 8. No importan las tildes,
  las mayúsculas, el género ni el plural: "roja" encuentra "Rojo".
- **Filtro por público:** Niña, Niño, Señora, Señor y Unisex.
- **Botones grandes de categoría,** que se pueden editar desde la app.
- **Registro rápido:**
  - foto con la cámara o desde la galería;
  - colores con su muestra;
  - tallas sugeridas según el público;
  - cuadrícula de cantidades por talla y color;
  - precio distinto por talla cuando hace falta.
- **Ficha de la prenda:**
  - precio en grande;
  - stock total;
  - tabla de talla por color, con − para registrar una venta y + para sumar stock.
- **Ventas:** al tocar − la app pregunta el precio cobrado (ya viene escrito; se cambia si hubo rebaja) y guarda la venta. El dashboard muestra el total de hoy, de 7 o de 30 días, barras por día, lo más vendido y el detalle con hora. Una venta equivocada se puede deshacer y la prenda vuelve al stock.
  Cada venta se guarda en una transacción con un código único: si la tablet se cuelga, no queda stock bajado sin venta, y la misma venta nunca se registra dos veces.
- **Usar como plantilla:** copia una prenda para registrar otra parecida en segundos.
- **Ajustes:**
  - sonidos de botones, con control de volumen;
  - tamaño de letra;
  - animaciones;
  - respaldo.
- **Respaldo:** guarda la base de datos y las fotos en un .zip.
- La pantalla no se apaga mientras la app está abierta.

## Instalar

Descarga el APK desde [Releases](../../releases). Necesita Android 7 o superior y fue probado en Android 16.

## Compilar

```bash
flutter pub get
flutter build apk --release
```

Para capturas o demostraciones, `--dart-define=DEMO=true` carga 12 prendas de ejemplo.

## Estructura

```
lib/
├── main.dart              arranque
├── db.dart                SQLite: categorías, prendas, variantes, ventas, ajustes y buscador
├── catalogo.dart          íconos, colores, tallas, público
├── ajustes.dart           preferencias
├── sonido.dart            sonidos de botones
├── respaldo.dart          exportar .zip
├── demo.dart              datos de ejemplo (solo con DEMO=true)
├── estilo/vidrio.dart     sistema visual Liquid Glass
└── pantallas/             intro, inicio, ficha, editar, ventas, ajustes
```

**Base de datos:**

- Cada categoría tiene muchas prendas (`categorias` 1—N `prendas`).
- Cada prenda tiene muchas variantes (`prendas` 1—N `variantes`). Una variante es una combinación de color y
  talla, con su cantidad y un precio opcional.
- Si borras una prenda, se borran también sus variantes (`ON DELETE CASCADE`).
- Si borras una categoría, sus prendas se quedan sin categoría (`SET NULL`).
- Cada venta guarda una copia del nombre, el color, la talla y el precio cobrado (`ventas.codigo` es `UNIQUE`). Si borras la prenda, la venta se conserva (`SET NULL`).

## Pruebas

```bash
flutter analyze
flutter test --coverage
```

Hay 69 pruebas automáticas:

- de caja blanca;
- de caja negra;
- de accesibilidad;
- de desempeño.

Cubren el 74 % del código, y más del 95 % de la lógica de negocio. El informe completo está en
[docs/PRUEBAS.md](docs/PRUEBAS.md). Sigue el formato ISO/IEC/IEEE 29119-3 e incluye una evaluación según
ISO/IEC 25010.

## Créditos

- Íconos: [Phosphor Icons](https://phosphoricons.com) (MIT). La falda, la corbata y la chompa están dibujadas
  con `CustomPainter`.
- Sonidos: [Button Sounds](https://github.com/joshwcomeau/button-sounds) de Josh Comeau (MIT), recortados a
  muestras cortas. La licencia está en `assets/sonidos/LICENSE-button-sounds.txt`.

## Licencia

[MIT](LICENSE)
