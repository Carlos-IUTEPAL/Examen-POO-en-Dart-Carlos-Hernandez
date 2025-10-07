// Sistema de Gestion de Pedidos de una Cafeteria
// Carlos Hernandez
// 31.471.924

import 'dart:async';
import 'dart:math';

//Interfaces
abstract class Preparable {
  Future<void> prepare();
}

abstract class Imprimible {
  String getDescripcion();
}

//Clase Abstractas
abstract class Bebida implements Preparable, Imprimible {
  final String nombre;
  final double precio;
  final String tamano;

  Bebida({required this.nombre, required this.precio, required this.tamano});

  int get tiempoPreparacion;

  @override
  Future<void> prepare() async {
    print('Preparando $nombre ($tamano)...');
    await Future.delayed(Duration(seconds: tiempoPreparacion * 10));
    print('$nombre listo.');
  }

  @override
  String getDescripcion() => '$nombre ($tamano) - \$${precio.toStringAsFixed(2)}';

  double calcularPrecio() {
    double ajuste = tamano == 'Grande' ? 1.5 : tamano == 'Mediano' ? 1.2 : 1.0;
    return precio * ajuste;
  }
}

//Clases Concretas (Clases con Comportamientos especificos)
//Clase para el Cafe
class Cafe extends Bebida {
  final bool esLatte;

  Cafe({required super.nombre, required super.precio, required super.tamano, this.esLatte = false});

  @override
  int get tiempoPreparacion => esLatte ? 3 : 2; // Latte = Mas tiempo de preparacion

  @override
  Future<void> prepare() async {
    print(esLatte ? 'Moliendo y vaporizando leche.' : 'Filtrando café negro.');
    await super.prepare();
  }

  @override
  String getDescripcion() => '${super.getDescripcion()} ${esLatte ? '(Latte)' : '(Negro)'}';
}

//Clase para el Tecito
class Te extends Bebida {
  final String tipo;

  Te({required super.nombre, required super.precio, required super.tamano, required this.tipo});

  @override
  int get tiempoPreparacion => tipo == 'Hierbas' ? 5 : 4; // Tecito = Aun mas lento

  @override
  Future<void> prepare() async {
    print('Infusionando $tipo.');
    await super.prepare();
  }

  @override
  String getDescripcion() => '${super.getDescripcion()} - $tipo';
}

//Clase para el Chocolate Caliente (+ Malvaviscos Opcionales que se tardan mas)
class ChocolateCaliente extends Bebida {
  final bool conMalvaviscos;

  ChocolateCaliente({required super.nombre, required super.precio, required super.tamano, this.conMalvaviscos = false});

  @override
  int get tiempoPreparacion => conMalvaviscos ? 4 : 3; // Extras = + Tiempo de preparacion

  @override
  Future<void> prepare() async {
    print('Calentando chocolate.');
    await super.prepare();
    if (conMalvaviscos) print('Agregando malvaviscos.');
  }

  @override
  String getDescripcion() => '${super.getDescripcion()} ${conMalvaviscos ? '(Con extras)' : ''}';
}

//Gestión de Pedidos

//Clase para los Items del Pedido
class ItemPedido {
  final Bebida bebida;
  final int cantidad;
  ItemPedido({required this.bebida, required this.cantidad});
  double get subtotal => bebida.calcularPrecio() * cantidad;
  String getDescripcion() => '${cantidad}x ${bebida.getDescripcion()} - \$${subtotal.toStringAsFixed(2)}';
}

//Clase para la gestion del Pedido
class Pedido {
  final String id;
  final List<ItemPedido> items;
  double get total => items.fold(0.0, (sum, item) => sum + item.subtotal);
  final _progresoController = StreamController<String>.broadcast();
  late final Stream<String> progresoStream = _progresoController.stream;

  Pedido({required this.items}) : id = _generarIdUnico();

  //Para Generar un ID Unico
  static String _generarIdUnico() {
    final random = Random();
    return 'PED-${DateTime.now().millisecondsSinceEpoch}-${random.nextInt(10000)}';
  }

  //Procesa de forma Asincrona el Pedido
  Future<void> procesarPedido() async {
    _progresoController.add('Pedido $id iniciado. Total: \$${total.toStringAsFixed(2)}');
    for (var item in items) {
      _progresoController.add('  - ${item.getDescripcion()}');
    }

    //Preparacion de Items
    final futures = items.map((item) async {
      for (int i = 0; i < item.cantidad; i++) {
        _progresoController.add('Preparando ${item.bebida.nombre} #${i+1}...');
        await item.bebida.prepare();
        _progresoController.add('${item.bebida.nombre} #${i+1} listo.');
      }
    }).toList();

    await Future.wait(futures);
    _progresoController.add('Pedido $id completado!');
    _progresoController.close();
  }

  //Descripcion del Pedido
  String getDescripcionCompleta() {
    final buffer = StringBuffer();
    buffer.writeln('Pedido ID: $id');
    buffer.writeln('Total: \$${total.toStringAsFixed(2)}');
    for (var item in items) buffer.writeln(item.getDescripcion());
    return buffer.toString();
  }
}

// Función main
void main() async {
  print('=== Sistema de Gestion de Pedidos de Cafeteria ===\n');

  final cafe = Cafe(nombre: 'Café', precio: 3.50, tamano: 'Mediano', esLatte: false);
  final latte = Cafe(nombre: 'Latte', precio: 4.00, tamano: 'Grande', esLatte: true);
  final te = Te(nombre: 'Té', precio: 2.50, tamano: 'Pequeño', tipo: 'Verde');
  final chocolate = ChocolateCaliente(nombre: 'Chocolate', precio: 3.00, tamano: 'Mediano', conMalvaviscos: true);

  final pedido = Pedido(items: [
    ItemPedido(bebida: cafe, cantidad: 1),
    ItemPedido(bebida: latte, cantidad: 2),
    ItemPedido(bebida: te, cantidad: 1),
    ItemPedido(bebida: chocolate, cantidad: 1),
  ]);

  print(pedido.getDescripcionCompleta());
  print('\n--- Procesando de forma Asincrona ---\n');

  final subscription = pedido.progresoStream.listen((msg) => print('📢 $msg'));
  await pedido.procesarPedido();
  await subscription.cancel();

  print('\n=== Fin del Sistema, Gracias por usar ===');
}