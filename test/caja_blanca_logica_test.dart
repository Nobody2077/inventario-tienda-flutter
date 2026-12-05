// PRUEBAS DE CAJA BLANCA — lógica pura.
// Se diseñan mirando el código: cada rama (if/else) de cada función tiene
// al menos un caso. Los IDs (CB-xx) se usan en docs/PRUEBAS.md.

import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tienda/catalogo.dart';
import 'package:inventario_tienda/db.dart';

Prenda _prenda(String nombre,
    {List<String> publico = const [],
    int? categoria,
    String categoriaNombre = '',
    double precio = 100,
    List<Variante>? variantes}) {
  final p = Prenda(
      nombre: nombre,
      categoriaId: categoria,
      publico: publico,
      precio: precio,
      variantes: variantes);
  p.categoriaNombre = categoriaNombre;
  p.textoBusqueda = textoBusqueda(p);
  return p;
}

void main() {
  group('normalizar()', () {
    test('CB-01 quita tildes, diéresis y ñ, y pasa a minúsculas', () {
      expect(normalizar('Señora Pingüino CAMISÓN'), 'senora pinguino camison');
    });
    test('CB-02 texto vacío queda vacío', () => expect(normalizar(''), ''));
  });

  group('raiz() — una prueba por rama', () {
    test('CB-03 rama "≤ 3 letras": no cambia (tallas)', () {
      expect(raiz('xl'), 'xl');
      expect(raiz('m'), 'm');
      expect(raiz('10'), '10');
      expect(raiz('ana'), 'ana');
    });
    test('CB-04 rama "termina en es": pantalones -> pantalon', () {
      expect(raiz('pantalones'), 'pantalon');
    });
    test('CB-05 rama "termina en s": faldas -> fald', () {
      expect(raiz('faldas'), 'fald');
    });
    test('CB-06 rama "vocal final a/o/e": roja -> roj, verde -> verd', () {
      expect(raiz('roja'), 'roj');
      expect(raiz('rojo'), 'roj');
      expect(raiz('verde'), 'verd');
    });
    test('CB-07 límite: "es" con palabra de 4 letras no se recorta doble', () {
      // "mies": length 4, no entra a la rama "es" (>4), sí a la de "s".
      expect(raiz('mies'), 'mie');
    });
    test('CB-08 masculino y femenino dan la misma raíz', () {
      for (final par in [
        ['blanca', 'blanco'],
        ['negras', 'negro'],
        ['amarilla', 'amarillo'],
        ['rosada', 'rosado'],
      ]) {
        expect(raiz(par[0]), raiz(par[1]), reason: par.join(' / '));
      }
    });
  });

  group('compararTallas()', () {
    test('CB-09 letras en orden de talla, no alfabético', () {
      final l = ['XL', 'S', 'XXL', 'M', 'XS', 'L']..sort(compararTallas);
      expect(l, ['XS', 'S', 'M', 'L', 'XL', 'XXL']);
    });
    test('CB-10 números en orden numérico (10 después de 8)', () {
      final l = ['10', '2', '8', '16', '4']..sort(compararTallas);
      expect(l, ['2', '4', '8', '10', '16']);
    });
    test('CB-11 mezcla: números antes que el resto, luego alfabético', () {
      final l = ['Única', '6', 'Bebé', '4']..sort(compararTallas);
      expect(l, ['4', '6', 'Bebé', 'Única']);
    });
    test('CB-12 letras sin importar mayúsculas', () {
      expect(compararTallas('s', 'M'), lessThan(0));
    });
  });

  group('formatoPrecio() y grupoSugerido()', () {
    test('CB-13 entero sin decimales, decimal con 2', () {
      expect(formatoPrecio(90), 'Bs 90');
      expect(formatoPrecio(89.5), 'Bs 89.50');
      expect(formatoPrecio(0), 'Bs 0');
    });
    test('CB-14 público infantil sugiere tallas de niños; adulto, letras', () {
      expect(grupoSugerido(['Niña']), 'Niños');
      expect(grupoSugerido(['Señora', 'Niño']), 'Niños');
      expect(grupoSugerido(['Señor']), 'Letras');
      expect(grupoSugerido([]), 'Letras');
    });
  });

  group('Prenda (getters calculados)', () {
    final p = _prenda('Chompa', precio: 90, variantes: [
      Variante(color: 'Rojo', talla: '4', cantidad: 3),
      Variante(color: 'Blanco', talla: '4', cantidad: 0),
      Variante(color: 'Rojo', talla: '6', cantidad: 2, precio: 100),
      Variante(color: 'Blanco', talla: '6', cantidad: 0),
    ]);
    test('CB-15 stockTotal suma todas las variantes', () {
      expect(p.stockTotal, 5);
    });
    test('CB-16 colores y tallas sin repetir, en orden de aparición', () {
      expect(p.colores, ['Rojo', 'Blanco']);
      expect(p.tallas, ['4', '6']);
    });
    test('CB-17 coloresConStock excluye los agotados', () {
      expect(p.coloresConStock, ['Rojo']);
    });
    test('CB-18 precioMin/Max consideran precio por talla', () {
      expect(p.precioMin, 90);
      expect(p.precioMax, 100);
    });
    test('CB-19 prenda sin variantes: stock 0, precio min = max = base', () {
      final v = _prenda('Vacía', precio: 50);
      expect(v.stockTotal, 0);
      expect(v.precioMin, 50);
      expect(v.precioMax, 50);
    });
  });

  group('filtrarPrendas() — buscador', () {
    final prendas = [
      _prenda('Falda plisada',
          publico: ['Señora'],
          categoria: 1,
          categoriaNombre: 'Faldas',
          variantes: [Variante(color: 'Azul marino', talla: 'M', cantidad: 1)]),
      _prenda('Chompa navideña',
          publico: ['Niña', 'Niño'],
          categoria: 2,
          categoriaNombre: 'Chompas',
          variantes: [Variante(color: 'Rojo', talla: '6', cantidad: 1)]),
      _prenda('Gorro', publico: ['Unisex'], categoria: 3),
      _prenda('Bufanda sin público', categoria: 3),
    ];
    List<String> nombres(List<Prenda> l) => l.map((p) => p.nombre).toList();

    test('CB-20 texto vacío y sin filtros devuelve todo', () {
      expect(filtrarPrendas(prendas).length, 4);
    });
    test('CB-21 todas las palabras deben coincidir (Y lógico)', () {
      expect(nombres(filtrarPrendas(prendas, texto: 'chompa roja')),
          ['Chompa navideña']);
      expect(filtrarPrendas(prendas, texto: 'chompa azul'), isEmpty);
    });
    test('CB-22 coincide por categoría, color compuesto y talla', () {
      expect(nombres(filtrarPrendas(prendas, texto: 'faldas')),
          ['Falda plisada']);
      expect(nombres(filtrarPrendas(prendas, texto: 'marino')),
          ['Falda plisada']);
      expect(nombres(filtrarPrendas(prendas, texto: 'talla 6')),
          ['Chompa navideña']);
    });
    test('CB-23 filtro de público incluye Unisex y prendas sin público', () {
      expect(nombres(filtrarPrendas(prendas, publico: 'Señor')),
          ['Gorro', 'Bufanda sin público']);
    });
    test('CB-24 filtro de categoría', () {
      expect(filtrarPrendas(prendas, categoria: 3).length, 2);
    });
    test('CB-25 espacios extra y mayúsculas no afectan', () {
      expect(filtrarPrendas(prendas, texto: '   CHOMPA    ').length, 1);
    });
  });

  test('CB-41 resumen de ventas: total, más vendidas y suma por día', () {
    Venta v(String n, double p, DateTime f) => Venta(
        codigo: '$n$f', nombre: n, color: 'Rojo', talla: 'M', precio: p, fecha: f);
    final r = resumirVentas([
      v('Falda', 80, DateTime(2026, 12, 5, 10)),
      v('Falda', 70, DateTime(2026, 12, 5, 18)), // rebaja
      v('Chompa', 85, DateTime(2026, 12, 6, 9)),
    ]);
    expect(r.total, 235);
    expect(r.cantidad, 3);
    expect(r.masVendidas.first, isA<MapEntry<String, int>>()
        .having((e) => e.key, 'nombre', 'Falda')
        .having((e) => e.value, 'unidades', 2));
    expect(r.porDia[DateTime(2026, 12, 5)], 150); // misma fecha, distinta hora
    expect(resumirVentas([]).total, 0); // límite: sin ventas
  });
}
