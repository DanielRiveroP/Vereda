-- Solo para una base local vacía. Todos los datos son ficticios.
USE vereda;
START TRANSACTION;

-- Hash BCrypt de ejemplo compartido por las cuentas de prueba.
SET @hash_demo = '$2a$10$dXJ3SW6G7P50lGmMkkmwe.20cQQubQ4PjQhSJEZB9nNZWzYViLS6a';

INSERT INTO usuario (id_usuario, nombre, email, password_hash, rol, fecha_registro)
VALUES
    (1, 'Lucía Ejemplo', 'lucia@example.test', @hash_demo, 'SENDERISTA', '2026-12-01 09:00:00'),
    (2, 'Mario Ejemplo', 'mario@example.test', @hash_demo, 'TECNICO', '2026-12-01 09:00:00'),
    (3, 'Elena Ejemplo', 'elena@example.test', @hash_demo, 'ADMINISTRADOR', '2026-12-01 09:00:00');

-- Cincuenta cuentas distintas permiten probar el umbral sin repetir votos.
INSERT INTO usuario (id_usuario, nombre, email, password_hash, rol, fecha_registro)
WITH RECURSIVE numeros AS (
    SELECT 1 AS numero
    UNION ALL
    SELECT numero + 1 FROM numeros WHERE numero < 50
)
SELECT 100 + numero, CONCAT('Senderista de prueba ', numero),
       CONCAT('senderista', numero, '@example.test'), @hash_demo,
       'SENDERISTA', '2026-12-01 09:00:00'
FROM numeros;

INSERT INTO perfil_accesibilidad (
    id_usuario, nivel_experiencia, pendiente_maxima, anchura_minima, firme_preferido,
    evitar_escalones, evitar_obstaculos
)
VALUES (1, 'PRINCIPIANTE', 8.00, 1.20, 'Tierra compacta', TRUE, TRUE);

-- GeoJSON en orden longitud, latitud. Los trazados solo sirven para pruebas.
SET @recorrido_mirador = '{"type":"LineString","coordinates":[[-15.552,28.060],[-15.550,28.063]]}';
SET @recorrido_pinar = '{"type":"LineString","coordinates":[[-15.575,28.042],[-15.571,28.046]]}';

INSERT INTO sendero (
    id_sendero, nombre, descripcion, isla, municipio, distancia_km, desnivel_m, duracion_min,
    dificultad, pendiente_maxima, anchura_minima, tipo_firme, tiene_escalones, obstaculos,
    estado_conservacion, recorrido, estado
)
VALUES
    (1, 'Paseo del Mirador', 'Paseo de prueba con un tramo ancho.', 'Gran Canaria', 'Teror',
     1.40, 35, 40, 'FACIL', 6.00, 1.50, 'Tierra compacta', FALSE, NULL,
     'BUENO', @recorrido_mirador, 'ABIERTO'),
    (2, 'Vuelta al Pinar', 'Ruta de prueba con un tramo de escalones.', 'Gran Canaria', 'Valleseco',
     3.70, 180, 95, 'MODERADA', 15.00, 0.90, 'Piedra', TRUE, 'Raíces en un tramo.',
     'REGULAR', @recorrido_pinar, 'PRECAUCION');

INSERT INTO favorito (id_usuario, id_sendero, fecha_guardado)
VALUES (1, 1, '2026-12-09 10:00:00'), (101, 2, '2026-12-10 10:00:00');

INSERT INTO propuesta (
    id_propuesta, id_usuario, id_administrador, nombre, descripcion, isla, municipio,
    recorrido, estado, fecha_creacion, id_sendero_publicado
)
VALUES
    (1, 1, NULL, 'Senda del Laurel', 'Propuesta que todavía admite votos.',
     'Gran Canaria', 'Teror', @recorrido_mirador, 'EN_VOTACION', '2026-12-02 09:00:00', NULL),
    (2, 1, NULL, 'Camino de la Fuente', 'Propuesta que acaba de alcanzar el umbral.',
     'Gran Canaria', 'Teror', @recorrido_mirador, 'EN_REVISION', '2026-12-02 09:00:00', NULL),
    (3, 1, 3, 'Circuito de los Pinos', 'Propuesta con inspección asignada.',
     'Gran Canaria', 'Valleseco', @recorrido_pinar, 'EN_INSPECCION', '2026-12-02 09:00:00', NULL),
    (4, 1, 3, 'Paseo del Mirador', 'Propuesta incorporada al catálogo tras la inspección.',
     'Gran Canaria', 'Teror', @recorrido_mirador, 'PUBLICADA', '2026-12-02 09:00:00', 1);

INSERT INTO voto (id_usuario, id_propuesta, fecha_voto)
SELECT usuario.id_usuario, propuesta.id_propuesta, '2026-12-03 10:00:00'
FROM usuario
CROSS JOIN propuesta
WHERE usuario.id_usuario BETWEEN 101 AND 150
    AND (propuesta.id_propuesta IN (2, 3, 4)
        OR (propuesta.id_propuesta = 1 AND usuario.id_usuario < 150));

INSERT INTO incidencia (
    id_incidencia, id_usuario, id_sendero, id_tecnico, titulo, tipo, descripcion,
    latitud, longitud, prioridad, estado, fecha_creacion, fecha_resolucion
)
VALUES
    (1, 1, 2, NULL, 'Piedras en el camino', 'OBSTACULO', 'Varias piedras estrechan el paso.',
     28.043000, -15.574000, 'MEDIA', 'PENDIENTE', '2026-12-10 09:00:00', NULL),
    (2, 101, 1, 2, 'Señal suelta', 'SENALIZACION', 'La señal del cruce se mueve.',
     28.061000, -15.551000, 'BAJA', 'RESUELTA', '2026-12-09 10:00:00', '2026-12-10 11:00:00');

INSERT INTO actuacion_tecnica (
    id_actuacion, id_incidencia, id_tecnico, resultado_revision, tipo_actuacion,
    descripcion, resultado, fecha_actuacion
)
VALUES
    (1, 2, 2, 'Se comprobó que la señal seguía legible.', 'Revisión',
     'Se dejó el soporte sujeto de forma provisional.', 'PARCIALMENTE_RESUELTA', '2026-12-09 13:00:00'),
    (2, 2, 2, 'La señal quedó estable y visible.', 'Reparación',
     'Se sustituyeron los tornillos y se verificó la fijación.', 'RESUELTA', '2026-12-10 11:00:00');

INSERT INTO inspeccion_tecnica (id_inspeccion, id_propuesta, id_tecnico, id_administrador)
VALUES (1, 3, 2, 3);

INSERT INTO inspeccion_tecnica (
    id_inspeccion, id_propuesta, id_tecnico, id_administrador, pendiente_maxima, anchura_minima,
    tipo_firme, tiene_escalones, estado_conservacion, observaciones, valoracion, estado, fecha_inspeccion
)
VALUES
    (2, 4, 2, 3, 6.00, 1.50, 'Tierra compacta', FALSE, 'BUENO',
     'Se comprobó el recorrido completo.', 'FAVORABLE', 'FINALIZADA', '2026-12-06 09:00:00');

COMMIT;
