# Base de datos de Vereda

El modelo del apartado 9 de la Entrega 2 usa MySQL 8.4, InnoDB y UTF-8. Incluye nueve tablas y tres roles de aplicación. Los PDF titulados *Entrega 1: Anteproyecto* y *Entrega 2: Planificación y diseño* son enunciados de la asignatura. El modelo concreto figura en *Vereda · Entregable 2*.

## Crear y cargar la base de datos

1. Arranca MySQL 8.4. Usa una cuenta local con permisos para crear la base de datos y las tablas.
2. Desde la raíz del repositorio ejecuta los scripts en este orden. El cliente pedirá la contraseña en cada comando.

   ```sh
   mysql --default-character-set=utf8mb4 -h localhost -u root -p -e "SOURCE database/schema.sql"
   mysql --default-character-set=utf8mb4 -h localhost -u root -p -e "SOURCE database/seed.sql"
   ```

3. Si `mysql` no está en el PATH de Windows, usa la ruta a `mysql.exe` en la carpeta `bin` de la instalación. También puedes abrir y ejecutar cada archivo completo en MySQL Workbench, deteniendo la ejecución si aparece un error.

Usa `schema.sql` para la instalación inicial. `seed.sql` es opcional, se ejecuta una sola vez sobre tablas vacías y usa identificadores fijos. Los nombres, correos, hashes de demostración y recorridos del ejemplo son para pruebas locales. La carga de ejemplo se hace en una transacción. Si falla desde Workbench, ejecuta `ROLLBACK;` antes de reintentar en esa sesión.

Para el futuro backend, crea una cuenta de conexión dedicada desde una sesión de administración. Sustituye la contraseña del ejemplo por una local y guárdala fuera de Git.

```sql
CREATE USER 'vereda_app'@'localhost' IDENTIFIED BY 'SUSTITUIR_POR_UNA_CONTRASENA_LOCAL';
GRANT SELECT, INSERT, UPDATE, DELETE ON vereda.* TO 'vereda_app'@'localhost';
```

## Comprobar la instalación

```sql
USE vereda;
SHOW TABLES;

SELECT rol, COUNT(*) AS usuarios
FROM usuario
GROUP BY rol;

SELECT p.id_propuesta, p.nombre, p.estado, COUNT(v.id_usuario) AS votos
FROM propuesta AS p
LEFT JOIN voto AS v ON v.id_propuesta = p.id_propuesta
GROUP BY p.id_propuesta, p.nombre, p.estado
ORDER BY p.id_propuesta;

SELECT i.titulo, i.estado, a.tipo_actuacion, a.resultado
FROM incidencia AS i
LEFT JOIN actuacion_tecnica AS a ON a.id_incidencia = i.id_incidencia
ORDER BY i.id_incidencia, a.fecha_actuacion;
```

Deben aparecer 9 tablas y 53 cuentas (51 senderistas, 1 técnico y 1 administradora). La primera propuesta tiene 49 votos. Las siguientes tienen 50 cada una y aparecen en revisión, en inspección y publicada. La consulta de incidencias muestra una pendiente y las dos actuaciones de la incidencia resuelta.

Puedes comprobar dos restricciones ejecutando estas sentencias por separado. MySQL debe rechazar ambas.

```sql
-- Favorito que ya existe en los datos de prueba (error 1062).
INSERT INTO favorito (id_usuario, id_sendero) VALUES (1, 1);

-- Incidencia que referencia un sendero inexistente (error 1452).
INSERT INTO incidencia (id_usuario, id_sendero, titulo, tipo, descripcion, prioridad)
VALUES (1, 99999, 'Prueba', 'OTRO', 'Sendero inexistente', 'BAJA');
```

## Modelo y reglas

- `usuario` guarda una cuenta y su rol. El `perfil_accesibilidad` es opcional y comparte la clave del usuario. Los roles del sistema son `SENDERISTA`, `TECNICO` y `ADMINISTRADOR`. Los permisos de estos roles los aplicará Spring Boot.
- `favorito` une usuario y sendero. `voto` une usuario y propuesta. Sus claves primarias compuestas impiden duplicados. El total de votos se calcula a partir de `voto`.
- `propuesta` guarda el autor, el administrador que la revisa y, cuando se publica, el sendero asociado. Ese sendero es único por propuesta y puede faltar en las demás fases.
- `incidencia` referencia un usuario, un sendero y, al asignarse, un técnico. Puede tener varias actuaciones. Una incidencia resuelta requiere fecha de resolución.
- `inspeccion_tecnica` registra una revisión de una propuesta. Cada inspección referencia al administrador que la asigna y al técnico encargado. Pueden existir varias inspecciones por propuesta y las medidas son opcionales. Una inspección finalizada requiere fecha y valoración.
- Las claves foráneas impiden borrar registros con referencias. Para conservar el historial se pueden desactivar usuarios y dar de baja senderos mediante sus estados.

El apartado 8 sitúa el flujo de negocio en la capa de servicios. El futuro backend comprobará los roles y la titularidad de los datos, incluida la privacidad del perfil de accesibilidad. Al votar, deberá bloquear la fila de la propuesta, comprobar que sigue en votación y contar los votos dentro de la misma transacción, con una lectura que vea los votos confirmados. Al registrar el voto 50 se actualizará el estado a `EN_REVISION` en esa misma transacción. Antes de publicar se comprobarán la aprobación administrativa y una inspección técnica favorable. El cierre de una incidencia requerirá comprobar que la actuación solucionó el problema. El SQL permite cargar ejemplos de todos esos procesos directamente.

En el modelo, la pendiente se expresa en porcentaje y la anchura en metros. Las imágenes se representan mediante una ruta o URL. Los recorridos se guardan como JSON con estructura GeoJSON y coordenadas en orden longitud, latitud. El futuro servicio deberá comprobar la estructura geográfica. Las pantallas incluyen recuperación de contraseña, pero los documentos no detallan cómo persistirla, por lo que queda fuera de este esquema inicial.

## Integración futura con Spring Data JPA

- Usa MySQL Connector/J y una URL como `jdbc:mysql://localhost:3306/vereda`. Configura `spring.datasource.username` y `spring.datasource.password` mediante variables de entorno.
- Con Hibernate 6.6, mapea los identificadores `INT AUTO_INCREMENT` a `Integer` con `@GeneratedValue(strategy = GenerationType.IDENTITY)`. Usa `@EmbeddedId` en `Favorito` y `Voto` y `@MapsId` para sus asociaciones. El perfil puede usar una asociación `@OneToOne` con `@MapsId`.
- Usa `@Enumerated(EnumType.STRING)` y constantes con los mismos nombres que los `ENUM` del esquema. Mapea `DECIMAL` a `BigDecimal`, `DATETIME` a `LocalDateTime` y las columnas booleanas opcionales a `Boolean`. Para `recorrido` se puede usar un `JsonNode` con Jackson y `@JdbcTypeCode(SqlTypes.JSON)`.
- Tras ejecutar los scripts a mano, configura `spring.jpa.hibernate.ddl-auto=validate` y `spring.sql.init.mode=never`. Podrás comprobar el mapeo completo cuando existan las entidades Java. [Inicialización de bases de datos en Spring Boot](https://docs.spring.io/spring-boot/how-to/data-initialization.html)

Referencia para las restricciones y los tipos del esquema. [Manual de MySQL 8.4](https://dev.mysql.com/doc/refman/8.4/en/create-table.html)
