// Ajustes: sonidos, volumen, tamaño de letra, animaciones, respaldo,
// ayuda y créditos (licencias de Phosphor Icons y Button Sounds).

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../ajustes.dart';
import '../estilo/vidrio.dart';
import '../respaldo.dart';
import '../sonido.dart';

const versionApp = '1.2.0';

class AjustesPantalla extends StatelessWidget {
  const AjustesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoVidrio(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Ajustes.i,
            builder: (context, _) {
              final a = Ajustes.i;
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(children: [
                    BotonVidrio(
                      desenfoque: true,
                      radio: 22,
                      etiqueta: 'Volver',
                      padding: const EdgeInsets.all(14),
                      alTocar: () => Navigator.pop(context),
                      child: const Icon(PhosphorIconsBold.arrowLeft, size: 26),
                    ),
                    const SizedBox(width: 14),
                    const Text('Ajustes',
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800)),
                  ]),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        children: [
                          const TituloSeccion('Sonido'),
                          _Tarjeta(children: [
                            SwitchListTile(
                              secondary: const Icon(
                                  PhosphorIconsRegular.speakerHigh,
                                  color: Tono.acento),
                              title: const Text('Sonidos de botones',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: const Text(
                                  'Clic suave al tocar, sonido al vender y al guardar'),
                              value: a.sonidos,
                              onChanged: (v) async {
                                await a.cambiarSonidos(v);
                                if (v) Sonido.tocar(Son.activar);
                              },
                            ),
                            ListTile(
                              enabled: a.sonidos,
                              leading: const Icon(
                                  PhosphorIconsRegular.speakerSimpleLow,
                                  color: Tono.acento),
                              title: const Text('Volumen',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: Slider(
                                value: a.volumen,
                                divisions: 10,
                                label: '${(a.volumen * 100).round()} %',
                                onChanged: a.sonidos ? a.cambiarVolumen : null,
                                onChangeEnd: (_) => Sonido.tocar(Son.toque),
                              ),
                            ),
                          ]),
                          const TituloSeccion('Pantalla'),
                          _Tarjeta(children: [
                            ListTile(
                              leading: const Icon(
                                  PhosphorIconsRegular.textAa,
                                  color: Tono.acento),
                              title: const Text('Tamaño de letra',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: SegmentedButton<double>(
                                  showSelectedIcon: false,
                                  segments: const [
                                    ButtonSegment(
                                        value: 1.0, label: Text('Normal')),
                                    ButtonSegment(
                                        value: 1.15, label: Text('Grande')),
                                    ButtonSegment(
                                        value: 1.3, label: Text('Muy grande')),
                                  ],
                                  selected: {a.escalaTexto},
                                  onSelectionChanged: (s) =>
                                      a.cambiarEscala(s.first),
                                ),
                              ),
                            ),
                            SwitchListTile(
                              secondary: const Icon(
                                  PhosphorIconsRegular.sparkle,
                                  color: Tono.acento),
                              title: const Text('Animaciones',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: const Text(
                                  'Entrada animada y aparición de los botones'),
                              value: a.animaciones,
                              onChanged: a.cambiarAnimaciones,
                            ),
                          ]),
                          const TituloSeccion('Datos'),
                          _Tarjeta(children: [
                            ListTile(
                              minTileHeight: 72,
                              leading: const Icon(PhosphorIconsRegular.export,
                                  color: Tono.acento),
                              title: const Text('Guardar respaldo',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: const Text(
                                  'Base de datos y fotos en un .zip (Drive, WhatsApp, Archivos)'),
                              onTap: () => exportarRespaldo(context),
                            ),
                          ]),
                          const TituloSeccion('Ayuda'),
                          const _Tarjeta(children: [
                            Padding(
                              padding: EdgeInsets.all(18),
                              child: Text(
                                '• Escribe varias palabras en el buscador: "falda roja 8". '
                                'No importan las tildes ni si escribes "roja" o "rojo".\n'
                                '• Toca Niña, Señora… para ver solo ese público.\n'
                                '• Mantén presionada una categoría para cambiarle nombre o ícono.\n'
                                '• En la ficha usa − cuando vendas una prenda.\n'
                                '• "Usar como plantilla" copia una prenda para registrar otra parecida.\n'
                                '• Guarda un respaldo cada noche.',
                                style: TextStyle(fontSize: 17, height: 1.55),
                              ),
                            ),
                          ]),
                          const TituloSeccion('Acerca de'),
                          _Tarjeta(children: [
                            ListTile(
                              leading: const Icon(PhosphorIconsRegular.info,
                                  color: Tono.acento),
                              title: const Text('Inventario Tienda',
                                  style: TextStyle(fontSize: 18)),
                              subtitle: const Text(
                                  'Versión $versionApp · Íconos: Phosphor Icons (MIT) · '
                                  'Sonidos: Button Sounds de Josh Comeau (MIT)'),
                            ),
                            ListTile(
                              leading: const Icon(PhosphorIconsRegular.scroll,
                                  color: Tono.acento),
                              title: const Text('Licencias',
                                  style: TextStyle(fontSize: 18)),
                              trailing:
                                  const Icon(PhosphorIconsRegular.caretRight),
                              onTap: () => showLicensePage(
                                context: context,
                                applicationName: 'Inventario Tienda',
                                applicationVersion: versionApp,
                              ),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final List<Widget> children;
  const _Tarjeta({required this.children});

  @override
  Widget build(BuildContext context) => Vidrio(
        radio: 24,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: children),
        ),
      );
}
