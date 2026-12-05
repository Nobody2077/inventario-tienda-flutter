// Utilidades compartidas por las pruebas de widgets.

import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_tienda/ajustes.dart';
import 'package:inventario_tienda/db.dart';
import 'package:inventario_tienda/estilo/vidrio.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Abre una base nueva en una carpeta temporal de la PC y carga 3 prendas.
Future<Directory> baseDePrueba() async {
  sqfliteFfiInit();
  final tmp = await Directory.systemTemp.createTemp('tienda_widget_');
  await BaseDatos.i.abrir(carpetaBase: tmp.path, fabrica: databaseFactoryFfi);
  final cats = await BaseDatos.i.categorias();
  int cat(String n) => cats.firstWhere((c) => c.nombre == n).id;

  await BaseDatos.i.guardarPrenda(Prenda(
    nombre: 'Corbata de seda',
    categoriaId: cat('Corbatas'),
    publico: ['Señor'],
    precio: 45,
    variantes: [Variante(color: 'Guindo', talla: 'Única', cantidad: 0)],
  ));
  await BaseDatos.i.guardarPrenda(Prenda(
    nombre: 'Chompa navideña',
    categoriaId: cat('Chompas'),
    publico: ['Niña', 'Niño'],
    precio: 85,
    variantes: [
      Variante(color: 'Rojo', talla: '4', cantidad: 2),
      Variante(color: 'Verde', talla: '4', cantidad: 1),
    ],
  ));
  await BaseDatos.i.guardarPrenda(Prenda(
    nombre: 'Falda plisada larga',
    categoriaId: cat('Faldas cristianas'),
    publico: ['Señora'],
    precio: 120,
    notas: 'Precio mínimo 110',
    variantes: [
      Variante(color: 'Azul marino', talla: 'S', cantidad: 0),
      Variante(color: 'Azul marino', talla: 'M', cantidad: 3),
    ],
  ));
  // En pruebas: sin animaciones (resultados inmediatos) y sin sonido.
  Ajustes.i
    ..animaciones = false
    ..sonidos = false;
  return tmp;
}

Future<void> cerrarBase(Directory tmp) async {
  await BaseDatos.i.cerrar();
  await tmp.delete(recursive: true);
}

/// Pantalla del tamaño de la Redmi Pad 2 en horizontal (1280x800 lógicos).
void tamanoTablet(WidgetTester t) {
  t.view.physicalSize = const Size(2560, 1600);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

/// Monta una pantalla y deja que termine de leer la base (E/S real).
Future<void> montar(WidgetTester t, Widget pantalla,
    {GlobalKey<NavigatorState>? nav}) async {
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(
      navigatorKey: nav,
      theme: temaVidrio(),
      home: pantalla,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await t.pump();
}

/// Ejecuta una acción que escribe en la base y espera a que termine.
Future<void> conBase(WidgetTester t, Future<void> Function() accion) async {
  await t.runAsync(() async {
    await accion();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

// Ignora el tamaño de la vista por defecto (evita advertencias de lint).
final dummy = PlatformDispatcher.instance;

/// Para flujos con varios pasos que mezclan pantalla y base (diálogo ->
/// guardar -> aviso -> recargar): alterna tiempo real (E/S de SQLite) y
/// tiempo simulado (animaciones) varias veces hasta que todo termina.
Future<void> esperarTodo(WidgetTester t, {int vueltas = 6}) async {
  for (var k = 0; k < vueltas; k++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)));
    await t.pump(const Duration(milliseconds: 200));
  }
}
