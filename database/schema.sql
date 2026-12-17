CREATE DATABASE IF NOT EXISTS vereda
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

USE vereda;

CREATE TABLE usuario (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    rol ENUM('SENDERISTA', 'ADMINISTRADOR', 'TECNICO') NOT NULL,
    foto_perfil VARCHAR(255),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_registro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_usuario_email UNIQUE (email)
) ENGINE=InnoDB;

-- La clave compartida permite un único perfil por usuario.
CREATE TABLE perfil_accesibilidad (
    id_usuario INT PRIMARY KEY,
    nivel_experiencia ENUM('PRINCIPIANTE', 'INTERMEDIO', 'AVANZADO'),
    pendiente_maxima DECIMAL(5,2),
    anchura_minima DECIMAL(5,2),
    firme_preferido VARCHAR(50),
    evitar_escalones BOOLEAN NOT NULL DEFAULT FALSE,
    evitar_obstaculos BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_perfil_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT ck_perfil_pendiente CHECK (pendiente_maxima >= 0),
    CONSTRAINT ck_perfil_anchura CHECK (anchura_minima > 0)
) ENGINE=InnoDB;

CREATE TABLE sendero (
    id_sendero INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT NOT NULL,
    isla VARCHAR(50) NOT NULL,
    municipio VARCHAR(100) NOT NULL,
    distancia_km DECIMAL(6,2) NOT NULL,
    desnivel_m INT NOT NULL,
    duracion_min INT NOT NULL,
    dificultad ENUM('FACIL', 'MODERADA', 'DIFICIL') NOT NULL,
    pendiente_maxima DECIMAL(5,2) NOT NULL,
    anchura_minima DECIMAL(5,2) NOT NULL,
    tipo_firme VARCHAR(50) NOT NULL,
    tiene_escalones BOOLEAN NOT NULL,
    obstaculos TEXT,
    estado_conservacion ENUM('BUENO', 'REGULAR', 'MALO') NOT NULL,
    recorrido JSON NOT NULL,
    imagen VARCHAR(255),
    estado ENUM('ABIERTO', 'PRECAUCION', 'CERRADO', 'INACTIVO') NOT NULL,
    CONSTRAINT ck_sendero_distancia CHECK (distancia_km > 0),
    CONSTRAINT ck_sendero_desnivel CHECK (desnivel_m >= 0),
    CONSTRAINT ck_sendero_duracion CHECK (duracion_min > 0),
    CONSTRAINT ck_sendero_pendiente CHECK (pendiente_maxima >= 0),
    CONSTRAINT ck_sendero_anchura CHECK (anchura_minima > 0)
) ENGINE=InnoDB;

CREATE TABLE favorito (
    id_usuario INT NOT NULL,
    id_sendero INT NOT NULL,
    fecha_guardado DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario, id_sendero),
    CONSTRAINT fk_favorito_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_favorito_sendero FOREIGN KEY (id_sendero) REFERENCES sendero (id_sendero)
) ENGINE=InnoDB;

CREATE TABLE propuesta (
    id_propuesta INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_administrador INT,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT NOT NULL,
    isla VARCHAR(50) NOT NULL,
    municipio VARCHAR(100) NOT NULL,
    recorrido JSON NOT NULL,
    imagen VARCHAR(255),
    estado ENUM('EN_VOTACION', 'EN_REVISION', 'EN_INSPECCION', 'APROBADA', 'RECHAZADA', 'PUBLICADA')
        NOT NULL DEFAULT 'EN_VOTACION',
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_sendero_publicado INT,
    CONSTRAINT fk_propuesta_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_propuesta_administrador FOREIGN KEY (id_administrador) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_propuesta_sendero FOREIGN KEY (id_sendero_publicado) REFERENCES sendero (id_sendero),
    CONSTRAINT uq_propuesta_sendero UNIQUE (id_sendero_publicado),
    CONSTRAINT ck_propuesta_publicacion CHECK (
        (estado = 'PUBLICADA' AND id_sendero_publicado IS NOT NULL AND id_administrador IS NOT NULL)
        OR (estado <> 'PUBLICADA' AND id_sendero_publicado IS NULL)
    )
) ENGINE=InnoDB;

-- El total se obtiene con COUNT; la clave compuesta impide votar dos veces.
CREATE TABLE voto (
    id_usuario INT NOT NULL,
    id_propuesta INT NOT NULL,
    fecha_voto DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id_usuario, id_propuesta),
    CONSTRAINT fk_voto_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_voto_propuesta FOREIGN KEY (id_propuesta) REFERENCES propuesta (id_propuesta)
) ENGINE=InnoDB;

CREATE TABLE incidencia (
    id_incidencia INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    id_sendero INT NOT NULL,
    id_tecnico INT,
    titulo VARCHAR(150) NOT NULL,
    tipo ENUM('DESPRENDIMIENTO', 'OBSTACULO', 'FIRME_DETERIORADO', 'SENALIZACION', 'CORTE', 'OTRO') NOT NULL,
    descripcion TEXT NOT NULL,
    latitud DECIMAL(9,6),
    longitud DECIMAL(9,6),
    imagen VARCHAR(255),
    prioridad ENUM('BAJA', 'MEDIA', 'ALTA') NOT NULL,
    estado ENUM('PENDIENTE', 'ASIGNADA', 'EN_PROCESO', 'RESUELTA', 'DESCARTADA')
        NOT NULL DEFAULT 'PENDIENTE',
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_resolucion DATETIME,
    CONSTRAINT fk_incidencia_usuario FOREIGN KEY (id_usuario) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_incidencia_sendero FOREIGN KEY (id_sendero) REFERENCES sendero (id_sendero),
    CONSTRAINT fk_incidencia_tecnico FOREIGN KEY (id_tecnico) REFERENCES usuario (id_usuario),
    CONSTRAINT ck_incidencia_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_incidencia_longitud CHECK (longitud BETWEEN -180 AND 180),
    CONSTRAINT ck_incidencia_asignacion CHECK (
        estado NOT IN ('ASIGNADA', 'EN_PROCESO') OR id_tecnico IS NOT NULL
    ),
    CONSTRAINT ck_incidencia_resuelta CHECK (estado <> 'RESUELTA' OR fecha_resolucion IS NOT NULL),
    CONSTRAINT ck_incidencia_fechas CHECK (fecha_resolucion >= fecha_creacion)
) ENGINE=InnoDB;

CREATE TABLE actuacion_tecnica (
    id_actuacion INT AUTO_INCREMENT PRIMARY KEY,
    id_incidencia INT NOT NULL,
    id_tecnico INT NOT NULL,
    resultado_revision TEXT NOT NULL,
    tipo_actuacion VARCHAR(100) NOT NULL,
    descripcion TEXT NOT NULL,
    imagen VARCHAR(255),
    resultado ENUM('RESUELTA', 'PARCIALMENTE_RESUELTA', 'PENDIENTE') NOT NULL,
    fecha_actuacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_actuacion_incidencia FOREIGN KEY (id_incidencia) REFERENCES incidencia (id_incidencia),
    CONSTRAINT fk_actuacion_tecnico FOREIGN KEY (id_tecnico) REFERENCES usuario (id_usuario)
) ENGINE=InnoDB;

CREATE TABLE inspeccion_tecnica (
    id_inspeccion INT AUTO_INCREMENT PRIMARY KEY,
    id_propuesta INT NOT NULL,
    id_tecnico INT NOT NULL,
    id_administrador INT NOT NULL,
    pendiente_maxima DECIMAL(5,2),
    anchura_minima DECIMAL(5,2),
    tipo_firme VARCHAR(50),
    tiene_escalones BOOLEAN,
    obstaculos TEXT,
    estado_conservacion ENUM('BUENO', 'REGULAR', 'MALO'),
    observaciones TEXT,
    imagen VARCHAR(255),
    valoracion ENUM('FAVORABLE', 'REQUIERE_MEJORAS', 'DESFAVORABLE'),
    estado ENUM('PENDIENTE', 'EN_PROCESO', 'FINALIZADA') NOT NULL DEFAULT 'PENDIENTE',
    fecha_inspeccion DATETIME,
    CONSTRAINT fk_inspeccion_propuesta FOREIGN KEY (id_propuesta) REFERENCES propuesta (id_propuesta),
    CONSTRAINT fk_inspeccion_tecnico FOREIGN KEY (id_tecnico) REFERENCES usuario (id_usuario),
    CONSTRAINT fk_inspeccion_administrador FOREIGN KEY (id_administrador) REFERENCES usuario (id_usuario),
    CONSTRAINT ck_inspeccion_pendiente CHECK (pendiente_maxima >= 0),
    CONSTRAINT ck_inspeccion_anchura CHECK (anchura_minima > 0),
    CONSTRAINT ck_inspeccion_finalizada CHECK (
        estado <> 'FINALIZADA' OR (fecha_inspeccion IS NOT NULL AND valoracion IS NOT NULL)
    )
) ENGINE=InnoDB;
