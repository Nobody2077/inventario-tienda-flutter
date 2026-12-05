# Informe de pruebas y calidad: Inventario Tienda v1.2.0

Formato basado en **ISO/IEC/IEEE 29119-3** (documentación de pruebas) y evaluación de calidad según
**ISO/IEC 25010:2023** (modelo de calidad del producto de software).

| Dato | Valor |
|---|---|
| Producto | Inventario Tienda 1.2.0 (Flutter 3.41.5, Dart 3.11.3) |
| Plataforma objetivo | Android 13 a 16, tablet 2560×1600 (Redmi Pad 2) |
| Fecha | 2026-12-04 |
| Entorno de pruebas automáticas | Windows 11, `flutter test` en la PC (sin dispositivos) |
| Entorno de pruebas manuales | Emulador Android (Pixel_5 con `wm size 1600x2560`, `wm density 320`) |
| Resultado | **69 pruebas automáticas, 69 aprobadas** · análisis estático sin observaciones · cobertura 74,4 % |

---

## 1. Plan de pruebas (resumen)

**Alcance:** registro de prendas, ventas y dashboard (v1.2), buscador, filtros, ficha con stock, ajustes, base de datos, migración,
accesibilidad y desempeño del buscador.

**Fuera de alcance:** integración con la cámara real de la tablet (se probó la del emulador), exportación del
respaldo a servicios externos (Drive, WhatsApp).

**Niveles y técnicas:**

| Nivel | Técnica | Archivo |
|---|---|---|
| Unitario: caja blanca | Cobertura de ramas, valores límite | `test/caja_blanca_logica_test.dart` |
| Integración: caja blanca | Base SQLite real (sqflite_common_ffi), restricciones, migración | `test/caja_blanca_base_datos_test.dart` |
| Sistema (UI): caja negra | Particiones de equivalencia, valores límite, casos de uso | `test/caja_negra_test.dart` |
| No funcional | Guías de accesibilidad de Flutter/WCAG, medición de tiempo | `test/calidad_no_funcional_test.dart` |
| Aceptación (manual) | Recorrido real en el emulador con capturas | `docs/capturas/` |

**Regla de seguridad:** `flutter test` se ejecuta **solo en la PC**. Nunca con la tablet conectada, porque en
otro proyecto Flutter desinstaló una app con datos reales.

**Cómo repetir:**
```
flutter analyze
flutter test --coverage
```

---

## 2. Casos de prueba de caja blanca (41)

Diseñados mirando el código: cada rama de cada función tiene al menos un caso.

| ID | Qué verifica | Técnica | Resultado |
|---|---|---|---|
| CB-01 | `normalizar` quita tildes, ü, ñ y pasa a minúsculas | Partición | ✅ |
| CB-02 | `normalizar('')` = `''` | Límite | ✅ |
| CB-03 | `raiz`: palabras de ≤ 3 letras no cambian (tallas `m`, `xl`, `10`) | Rama 1 | ✅ |
| CB-04 | `raiz`: rama "-es" (pantalones → pantalon) | Rama 2 | ✅ |
| CB-05 | `raiz`: rama "-s" (faldas → fald) | Rama 3 | ✅ |
| CB-06 | `raiz`: rama vocal final (roja/rojo → roj) | Rama 4 | ✅ |
| CB-07 | `raiz`: "-es" en palabra de 4 letras no recorta doble | Límite | ✅ |
| CB-08 | Masculino y femenino dan la misma raíz (blanca/blanco…) | Partición | ✅ |
| CB-09 | Tallas en letras ordenadas XS<S<M<L<XL<XXL | Rama | ✅ |
| CB-10 | Tallas numéricas en orden numérico (8 < 10) | Rama | ✅ |
| CB-11 | Mezcla: números primero, luego texto | Rama | ✅ |
| CB-12 | Letras sin importar mayúsculas | Partición | ✅ |
| CB-13 | `formatoPrecio`: entero, decimal y 0 | Límite | ✅ |
| CB-14 | Tallas sugeridas según público | Partición | ✅ |
| CB-15 | `stockTotal` suma variantes | Cálculo | ✅ |
| CB-16 | Colores y tallas sin repetir, en orden | Cálculo | ✅ |
| CB-17 | `coloresConStock` excluye agotados | Rama | ✅ |
| CB-18 | Precio mínimo y máximo con precio por talla | Cálculo | ✅ |
| CB-19 | Prenda sin variantes: stock 0, precio base | Límite | ✅ |
| CB-20 | Búsqueda vacía devuelve todo | Límite | ✅ |
| CB-21 | Todas las palabras deben coincidir (Y lógico) | Rama | ✅ |
| CB-22 | Coincide por categoría, color compuesto y talla | Partición | ✅ |
| CB-23 | Filtro de público incluye Unisex y prendas sin público | Rama | ✅ |
| CB-24 | Filtro de categoría | Rama | ✅ |
| CB-25 | Espacios extra y mayúsculas no afectan | Límite | ✅ |
| CB-26 | La base nueva trae 14 categorías en orden | Integración | ✅ |
| CB-27 | Guardar y leer: la prenda vuelve igual | Integración | ✅ |
| CB-28 | Editar reemplaza variantes sin duplicar | Integración | ✅ |
| CB-29 | Cantidad negativa se guarda como 0 | Límite | ✅ |
| CB-30 | Borrar prenda borra variantes (`ON DELETE CASCADE`) | Restricción | ✅ |
| CB-31 | Borrar categoría deja prendas sin categoría (`SET NULL`) | Restricción | ✅ |
| CB-32 | Crear y editar categoría | Integración | ✅ |
| CB-33 | Ajustes: guardar, sobrescribir y leer | Integración | ✅ |
| CB-34 | Persistencia al cerrar y reabrir la base | Fiabilidad | ✅ |
| CB-35 | Migración v1 → v3 crea `ajustes` y `ventas` sin perder prendas | Fiabilidad | ✅ |
| CB-36 | Carpeta de fotos creada; `archivoFoto(null)` = null | Límite | ✅ |
| CB-37 | Vender baja 1 del stock y la venta persiste al cerrar y reabrir la base | Fiabilidad | ✅ |
| CB-38 | El mismo código de venta enviado 3 veces a la vez = 1 venta; el stock baja 1 vez (doble toque, reintento tras cuelgue) | Idempotencia | ✅ |
| CB-39 | Sin stock no se vende y no queda nada a medias (transacción) | Atomicidad + límite | ✅ |
| CB-40 | Deshacer devuelve el stock; borrar la prenda conserva la venta (`SET NULL`) | Restricción | ✅ |
| CB-41 | Resumen: total, más vendidas y suma por día; lista vacía = 0 | Cálculo + límite | ✅ |

## 3. Casos de prueba de caja negra (22)

Diseñados desde lo que ve la usuaria, sin mirar el código. Pantalla simulada de 1280×800 dp (tablet
horizontal).

| ID | Entrada / acción | Resultado esperado | Técnica | Resultado |
|---|---|---|---|---|
| CN-01 | Abrir la app | 14 categorías, "Todas" y "3 prendas" | Caso de uso | ✅ |
| CN-02 | Buscar "falda" | Solo la falda, "1 prenda" | Partición válida | ✅ |
| CN-03 | Buscar "NIÑA" y luego "nina" | Mismo resultado | Partición | ✅ |
| CN-04 | Buscar "chompa roja" (color guardado "Rojo") | Encuentra la chompa | Partición | ✅ |
| CN-05 | Buscar "zapato" | "No encontré nada", "0 prendas" | Partición inválida | ✅ |
| CN-06 | Filtro "Señor" + "Todas" | Solo prendas de señor | Partición | ✅ |
| CN-07 | Prenda con stock 0 | Etiqueta "Agotado" | Límite (0) | ✅ |
| CN-08 | Tocar "Chompas" | Lista sus prendas | Caso de uso | ✅ |
| CN-09 | Botón limpiar | Vuelve a categorías | Caso de uso | ✅ |
| CN-10 | Guardar sin precio | Aviso "Falta el precio" | Partición inválida | ✅ |
| CN-11 | Precio "0" | Aviso "Falta el precio" | Límite inferior | ✅ |
| CN-12 | Escribir "abc12x" en precio | Solo queda "12" | Partición inválida | ✅ |
| CN-13 | Sin nombre ni categoría | Aviso pidiendo nombre o categoría | Partición inválida | ✅ |
| CN-14 | Elegir público "Niña" | Tallas 2…16, no XL | Partición | ✅ |
| CN-15 | 2 colores × 2 tallas, precio "75,5", sin nombre | 4 celdas; se guarda "Faldas · Rojo", 75.5, stock 2 | Caso de uso + límite (coma decimal) | ✅ |
| CN-16 | Abrir ficha | Precio "Bs 85" y stock total | Caso de uso | ✅ |
| CN-17 | Tocar "−", cambiar 85 por 80 y Vender | Aviso "Vendida…", el stock baja a 1 y el dashboard muestra Bs 80 | Caso de uso | ✅ |
| CN-18 | Variante con stock 0 | Botón "−" deshabilitado | Límite (0) | ✅ |
| CN-19 | Apagar "Sonidos de botones" | Se guarda en la base | Caso de uso | ✅ |
| CN-20 | Tamaño de letra "Muy grande" | Escala 1.3 | Caso de uso | ✅ |
| CN-21 | Tocar "−" y Cancelar | No se registra ninguna venta | Partición inválida | ✅ |
| CN-22 | Abrir y cerrar el diálogo de cantidad | La pantalla sigue funcionando (regresión de D-04) | Regresión | ✅ |

## 4. Pruebas no funcionales (6)

| ID | Qué verifica | Criterio | Medición | Resultado |
|---|---|---|---|---|
| NF-01 | Inicio: zonas tocables y etiquetas | ≥ 48×48 dp (Android) y etiqueta para TalkBack | Cumple | ✅ |
| NF-02 | Ficha: zonas tocables y etiquetas | Igual | Cumple (tras corrección, ver §6) | ✅ |
| NF-03 | Formulario: zonas tocables y etiquetas | Igual | Cumple | ✅ |
| NF-04 | Ajustes: zonas tocables y etiquetas | Igual | Cumple | ✅ |
| NF-05 | Contraste de texto en el inicio | WCAG 2.1 AA: 4,5:1 | Cumple | ✅ |
| NF-06 | Buscar "chompa roja talla m" entre 5.000 prendas | < 50 ms | **≈ 1 ms** en la PC (167 resultados) | ✅ |

## 5. Cobertura de código

| Archivo | Líneas cubiertas | % |
|---|---|---|
| lib/catalogo.dart | 93/95 | 97,9 |
| lib/db.dart | 171/178 | 96,1 |
| lib/estilo/vidrio.dart | 128/134 | 95,5 |
| lib/pantallas/ajustes_pantalla.dart | 49/54 | 90,7 |
| lib/pantallas/editar.dart | 209/296 | 70,6 |
| lib/pantallas/inicio.dart | 188/273 | 68,9 |
| lib/pantallas/ficha.dart | 144/213 | 67,6 |
| lib/ajustes.dart | 9/21 | 42,9 |
| lib/sonido.dart | 2/13 | 15,4 |
| lib/pantallas/intro.dart | 3/47 | 6,4 |
| lib/respaldo.dart | 0/17 | 0,0 |
| **Total** | **996/1341** | **74,3** |

La lógica de negocio (búsqueda, base de datos, catálogo) supera el 95 %. Los archivos con baja cobertura
dependen del dispositivo (audio, compartir archivos, animación de entrada con temporizador) y se verificaron
a mano (§7).

## 6. Defectos encontrados

| ID | Severidad | Descripción | Detectado por | Estado |
|---|---|---|---|---|
| D-01 | Alta | Buscar "roja" no encontraba prendas guardadas como "Rojo" (género/plural) | Prueba manual en emulador | Corregido: `raiz()` |
| D-02 | Crítica | Al extraer la búsqueda a una función, la expresión `\s+` quedó `s+`: se partían las palabras en cada "s" | CB-21, CB-22, CB-25 | Corregido antes de publicar |
| D-04 | Alta | Al cerrar un diálogo con texto (cantidad, precio por talla, categoría) aparecía la pantalla roja `_dependents.isEmpty`: el controlador se liberaba durante la animación de salida. Existía desde v1.0 | Prueba manual en emulador (v1.2) | Corregido con `liberarAlCerrar()`; CN-22 reproduce el error sin la corrección |
| D-03 | Media | La foto de la ficha se podía tocar pero no tenía etiqueta para lectores de pantalla | NF-02 | Corregido: `Semantics` |

D-02 demuestra el valor de las pruebas automáticas: el error no estaba en ninguna versión instalada y habría
llegado a la tablet sin ellas.

## 7. Verificación manual en emulador (aceptación)

| Verificación | Evidencia | Resultado |
|---|---|---|
| Diálogo del sistema para permiso de cámara | `capturas/06_permiso_camara.png` | ✅ |
| Foto con cámara → prenda guardada → aparece en inicio y búsqueda | `capturas/07` a `12` | ✅ |
| Migración real v1 → v2 en el dispositivo (13 prendas conservadas) | `capturas/13_inicio_v1_1.png` | ✅ |
| Animación de entrada | `capturas/14_intro.png` | ✅ |
| Pantalla de ajustes | `capturas/15_ajustes.png` | ✅ |
| El sonido se reproduce | logcat: `AudioTrack stop… 15435 frames` = 0,35 s × 44.100 Hz, la duración exacta de `toque.ogg` | ✅ |
| Vista vertical | `capturas/11_vertical.png` | ✅ |
| Migración real v2 → v3 en el dispositivo (13 prendas conservadas) | Inicio tras instalar encima | ✅ |
| Vender con rebaja (90 → 80) desde la ficha | `capturas/16_vender_precio.png` | ✅ |
| Dashboard de ventas del día | `capturas/17_ventas_hoy.png` | ✅ |
| Matar la app (`am kill` + `force-stop`) y reabrir: la venta sigue ahí | Dashboard tras reabrir | ✅ |

## 8. Evaluación ISO/IEC 25010

| Característica | Subcaracterística | Evidencia | Valoración |
|---|---|---|---|
| **Adecuación funcional** | Completitud, corrección | CB-01…36, CN-01…20 aprobadas | Alta |
| **Eficiencia de desempeño** | Comportamiento temporal | NF-06: ≈ 1 ms/búsqueda con 5.000 prendas; fotos decodificadas a 420 px en la rejilla; desenfoque solo en 3–4 piezas | Alta |
| **Compatibilidad** | Coexistencia | El audio usa `mixWithOthers`: no corta la música de otras apps | Alta |
| **Capacidad de interacción** (usabilidad) | Accesibilidad, protección ante errores | NF-01…05; avisos claros (CN-10…13); botón "−" deshabilitado en 0 (CN-18); confirmación antes de borrar | Alta |
| **Fiabilidad** | Tolerancia a fallos, recuperabilidad | Transacciones en guardado; migración probada (CB-35 y en dispositivo); respaldo .zip; sin sonido la app sigue funcionando | Media-alta (falta restaurar respaldo desde la app) |
| **Seguridad** | Confidencialidad | Datos solo en la tablet, sin internet ni cuentas; la galería no pide permiso (selector del sistema); cámara con permiso explícito | Alta para el uso previsto |
| **Mantenibilidad** | Modularidad, capacidad de prueba | Carpetas `estilo/`, `pantallas/`; búsqueda en funciones puras; `flutter analyze` sin observaciones; 62 pruebas | Alta |
| **Flexibilidad** (portabilidad) | Adaptabilidad | Diseño adaptable horizontal/vertical (`capturas/11`); tamaño de letra configurable | Media-alta (solo Android probado) |

## 9. Riesgos residuales

0. **Corte de energía en el instante exacto de una venta:** la transacción garantiza todo o nada. Si se pierde, la venta no aparece y el stock no baja, y basta con registrarla de nuevo.
1. **No se puede restaurar un respaldo desde la app** (solo exportar). Mitigación: el .zip contiene `tienda.db` y las fotos.
2. **APK firmado con la llave de depuración:** sirve para uso personal, no para Play Store.
3. **La cámara real de la tablet no se probó**; solo la del emulador.
