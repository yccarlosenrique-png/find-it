import '../models/chat.dart';
import '../models/item.dart';

/// Datos de demostración. Se reemplazan por Firestore al conectar Firebase.
class SeedData {
  static const demoUserId = 'u-carlos';
  static const demoEmail = 'carlos.yana@jbasadre.edu.pe';

  /// Centro aproximado del campus (se usa como ubicación por defecto en el mapa).
  static const campusLat = -18.0066;
  static const campusLng = -70.2463;

  static DateTime _ago({int days = 0, int hours = 0, int minutes = 0}) =>
      DateTime.now().subtract(Duration(days: days, hours: hours, minutes: minutes));

  static List<Item> items() {
    Item it(
      String id,
      String title,
      String desc,
      Category cat,
      ItemType type,
      ItemStatus status,
      String place,
      double dLat,
      double dLng,
      DateTime date,
      String ownerId,
      String ownerName, {
      List<String> photos = const [],
      String? contact,
    }) =>
        Item(
          id: id,
          type: type,
          status: status,
          title: title,
          description: desc,
          category: cat,
          photos: photos,
          place: place,
          lat: campusLat + dLat,
          lng: campusLng + dLng,
          date: date,
          ownerId: ownerId,
          ownerName: ownerName,
          ownerEmail: emailOf(ownerName),
          contactEmail: contact == null ? null : emailOf(contact),
          createdAt: date.add(const Duration(minutes: 40)),
          contactName: contact,
        );

    return [
      it('i-mochila-negra', 'Mochila negra Adidas',
          'Mochila negra con logo blanco, bolsillo frontal con cierre roto. Tenía un cuaderno de Matemática y un cargador USB-C dentro.',
          Category.accesorios, ItemType.lost, ItemStatus.lost, 'Biblioteca', 0.0006, -0.0004, _ago(hours: 2), 'u-lucia', 'Lucía Mamani',
          photos: ['assets/items/mochila_negra_hero.jpg', 'assets/items/mochila_negra.jpg']),
      it('i-audifonos', 'Audífonos', 'Audífonos inalámbricos negros, de diadema. Estaban en la mesa junto a la ventana.',
          Category.tecnologia, ItemType.lost, ItemStatus.lost, 'Biblioteca', 0.0005, -0.0003, _ago(days: 1, hours: 3), 'u-ana', 'Ana Quispe',
          photos: ['assets/items/audifonos.jpg']),
      it('i-tomatodo', 'Tomatodo azul', 'Tomatodo metálico azul de 750 ml con un sticker de montaña en la base.',
          Category.accesorios, ItemType.lost, ItemStatus.found, 'Aula 304', -0.0004, 0.0006, _ago(days: 2, hours: 5), SeedData.demoUserId, 'Carlos Yana',
          photos: ['assets/items/tomatodo.jpg'], contact: 'Lucía Mamani'),
      it('i-mochila-azul', 'Mochila azul con llavero', 'Mochila azul encontrada debajo de una mesa. Tiene un llavero de dinosaurio.',
          Category.accesorios, ItemType.found, ItemStatus.found, 'Laboratorio 2', -0.0007, -0.0002, _ago(days: 2, hours: 8), 'u-jorge', 'Jorge Ramos',
          photos: ['assets/items/mochila_azul.jpg']),
      it('i-carnet', 'Carnet de estudiante', 'Carnet del instituto con cinta azul. A nombre de Diego F.',
          Category.documentos, ItemType.lost, ItemStatus.lost, 'Patio principal', 0.0001, 0.0001, _ago(days: 3), 'u-diego', 'Diego Flores',
          photos: ['assets/items/carnet.jpg']),
      it('i-mochila-gris', 'Mochila gris Totto', 'Mochila gris con cierres rojos, la dejé en una silla de la cafetería.',
          Category.accesorios, ItemType.lost, ItemStatus.lost, 'Cafetería', 0.0009, 0.0008, _ago(days: 4), 'u-maria', 'María Huamán',
          photos: ['assets/items/mochila_gris.jpg']),
      it('i-sony', 'Audífonos Sony', 'Audífonos Sony WH-CH520 negros, con estuche gris. Los dejé en una mesa del segundo piso.',
          Category.tecnologia, ItemType.lost, ItemStatus.lost, 'Biblioteca – 2.º piso', 0.0006, -0.0005, _ago(days: 5), SeedData.demoUserId, 'Carlos Yana',
          photos: ['assets/items/audifonos_sony.jpg', 'assets/items/audifonos_2.jpg', 'assets/items/audifonos_3.jpg'], contact: 'Ana Quispe'),
      it('i-calculadora', 'Calculadora Casio', 'Calculadora científica Casio fx-991, con mi nombre grabado atrás.',
          Category.tecnologia, ItemType.lost, ItemStatus.lost, 'Laboratorio 1', -0.0006, -0.0006, _ago(days: 9), SeedData.demoUserId, 'Carlos Yana',
          photos: ['assets/items/calculadora.jpg']),
      it('i-llaves', 'Llaves con llavero', 'Dos llaves y un llavero de Machu Picchu. Las tengo en secretaría.',
          Category.otros, ItemType.found, ItemStatus.found, 'Cafetería', 0.0008, 0.0009, _ago(days: 6), 'u-rosa', 'Rosa Condori'),
      it('i-paraguas', 'Paraguas negro', 'Paraguas plegable negro encontrado en el perchero.',
          Category.otros, ItemType.found, ItemStatus.found, 'Cafetería', 0.0009, 0.0007, _ago(hours: 3), 'u-jorge', 'Jorge Ramos'),
      it('i-usb', 'Memoria USB Kingston 32 GB', 'USB plateada con una cinta roja. Tiene trabajos del curso de Redes.',
          Category.tecnologia, ItemType.lost, ItemStatus.lost, 'Laboratorio de cómputo', -0.0005, -0.0007, _ago(days: 7), 'u-diego', 'Diego Flores'),
      it('i-dni', 'DNI', 'DNI encontrado en los servicios higiénicos del primer piso. Entregado en secretaría.',
          Category.documentos, ItemType.found, ItemStatus.returned, 'Pabellón A', 0.0002, -0.0009, _ago(days: 10), 'u-rosa', 'Rosa Condori'),
      it('i-carnet-carlos', 'Carnet de biblioteca', 'Carnet de biblioteca a mi nombre.',
          Category.documentos, ItemType.lost, ItemStatus.returned, 'Biblioteca', 0.0005, -0.0004, _ago(days: 12), SeedData.demoUserId, 'Carlos Yana',
          photos: ['assets/items/carnet.jpg'], contact: 'Rosa Condori'),
      it('i-lentes', 'Lentes con montura negra', 'Lentes de medida en estuche azul.',
          Category.accesorios, ItemType.lost, ItemStatus.returned, 'Aula 201', -0.0002, 0.0004, _ago(days: 14), SeedData.demoUserId, 'Carlos Yana',
          contact: 'Jorge Ramos'),
      it('i-cargador', 'Cargador de laptop HP', 'Cargador HP de 65 W con cable largo.',
          Category.tecnologia, ItemType.found, ItemStatus.returned, 'Laboratorio 2', -0.0007, -0.0003, _ago(days: 15), SeedData.demoUserId, 'Carlos Yana',
          contact: 'Ana Quispe'),
    ];
  }

  /// Correo institucional de las personas de demostración: "Lucía Mamani" → lucia.mamani@jbasadre.edu.pe
  static String emailOf(String name) =>
      '${Item.normalize(name).trim().split(RegExp(r'\s+')).join('.')}@jbasadre.edu.pe';

  static Map<String, List<ChatMessage>> chats() {
    ChatMessage m(String who, String text, DateTime at) => ChatMessage(fromEmail: emailOf(who), fromName: who, text: text, sentAt: at);
    return {
      'i-tomatodo': [
        m('Lucía Mamani', '¡Hola! Creo que encontré tu tomatodo en el Aula 304 😊', _ago(minutes: 50)),
        m('Carlos Yana', '¡Sí! Es mío, tiene un sticker de montaña en la base.', _ago(minutes: 48)),
        m('Lucía Mamani', 'Coincide. ¿Te lo entrego en la biblioteca a las 12:00?', _ago(minutes: 47)),
      ],
      'i-sony': [
        m('Ana Quispe', 'Hola, vi unos audífonos parecidos en la biblioteca. ¿Tienen estuche gris?', _ago(hours: 1)),
        m('Ana Quispe', 'Los dejé con la bibliotecaria por si acaso.', _ago(minutes: 55)),
      ],
    };
  }

  static List<AppNotification> notifications() => [
        AppNotification(
            kind: NotificationKind.message,
            title: 'Nuevo mensaje de Lucía',
            body: '“¿Te lo entrego en la biblioteca a las 12:00?”',
            createdAt: _ago(minutes: 5),
            itemId: 'i-tomatodo'),
        AppNotification(
            kind: NotificationKind.match,
            title: '¡Encontraron tu objeto!',
            body: 'Alguien reportó un Tomatodo azul que coincide con tu búsqueda.',
            createdAt: _ago(hours: 1),
            itemId: 'i-tomatodo'),
        AppNotification(
            kind: NotificationKind.alert,
            title: 'Alerta: “paraguas”',
            body: 'Se publicó un paraguas negro encontrado en Cafetería.',
            createdAt: _ago(hours: 3),
            itemId: 'i-paraguas',
            read: true),
        AppNotification(
            kind: NotificationKind.closed,
            title: 'Caso cerrado',
            body: 'Marcaste “Carnet de biblioteca” como devuelto. ¡Gracias por ayudar!',
            createdAt: _ago(days: 4),
            itemId: 'i-carnet-carlos',
            read: true),
        AppNotification(
            kind: NotificationKind.category,
            title: 'Nuevo en Tecnología',
            body: '3 objetos nuevos en la categoría que sigues.',
            createdAt: _ago(days: 5),
            read: true),
      ];
}
