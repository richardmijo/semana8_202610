/// Catálogo estático de barrios de Loja.
///
/// Semana 8 (Tema 3, B.1):
/// Un catálogo pequeño de solo lectura no necesita una tabla en SQLite ni claves
/// en SharedPreferences: vive como constante en memoria (o en un asset JSON).
/// En la tabla `notes` solo almacenamos `neighborhood_id` (`int?`), columna
/// agregada en la migración a versión 2.
class Neighborhood {
  const Neighborhood({required this.id, required this.name});

  final int id;
  final String name;
}

/// Barrios de ejemplo de Loja usados en las actividades de clase (Reporta Loja).
const List<Neighborhood> lojaNeighborhoods = [
  Neighborhood(id: 1, name: 'San Sebastián'),
  Neighborhood(id: 2, name: 'El Valle'),
  Neighborhood(id: 3, name: 'Sucre'),
  Neighborhood(id: 4, name: 'Punzara'),
  Neighborhood(id: 5, name: 'Zamora Huayco'),
  Neighborhood(id: 6, name: 'Carigán'),
];

/// Devuelve el nombre del barrio para un [id] dado, o `null` si no existe.
String? neighborhoodNameById(int? id) {
  if (id == null) return null;
  for (final neighborhood in lojaNeighborhoods) {
    if (neighborhood.id == id) return neighborhood.name;
  }
  return null;
}
