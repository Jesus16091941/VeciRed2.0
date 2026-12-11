-- VeciRed 2.0 - Script de base de datos (intento / version preliminar)
-- Este script es el resultado al que se logro llegar para la entrega final:
-- se obtuvo exportando SOLO LA ESTRUCTURA (sin datos) de la base usada por el
-- backend (MariaDB 11.8), con 20 tablas. No incluye datos de prueba ni usuarios,
-- y no ha sido probado aun en una instalacion completamente nueva.
-- Uso sugerido: CREATE DATABASE vecired CHARACTER SET utf8mb4; USE vecired; SOURCE schema.sql;

-- --------------------------------------------------------
-- Versión del servidor:         11.8.9-MariaDB-ubu2404 - mariadb.org binary distribution
-- SO del servidor:              debian-linux-gnu
-- HeidiSQL Versión:             12.20.0.7320
-- --------------------------------------------------------

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET NAMES utf8 */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

-- Volcando estructura para tabla vecired.archivos_profesional
CREATE TABLE IF NOT EXISTS `archivos_profesional` (
  `id_archivo_profesional` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `tipo_archivo` enum('certificado','acreditacion','fotografia_trabajo','referencia','otro','foto_perfil') NOT NULL,
  `nombre_archivo` varchar(255) NOT NULL,
  `ruta_archivo` varchar(500) NOT NULL,
  `descripcion` text DEFAULT NULL,
  `estado_revision` enum('pendiente','aprobado','rechazado') NOT NULL DEFAULT 'pendiente',
  `fecha_subida` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_archivo_profesional`),
  KEY `idx_archivos_profesional_perfil` (`id_perfil_profesional`),
  CONSTRAINT `fk_archivos_profesional_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.archivos_solicitud
CREATE TABLE IF NOT EXISTS `archivos_solicitud` (
  `id_archivo_solicitud` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_solicitud` int(10) unsigned NOT NULL,
  `nombre_archivo` varchar(255) NOT NULL,
  `ruta_archivo` varchar(500) NOT NULL,
  `tipo_archivo` varchar(50) NOT NULL,
  `fecha_subida` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_archivo_solicitud`),
  KEY `idx_archivos_solicitud` (`id_solicitud`),
  CONSTRAINT `fk_archivos_solicitud_solicitud` FOREIGN KEY (`id_solicitud`) REFERENCES `solicitudes` (`id_solicitud`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.certificaciones_profesional
CREATE TABLE IF NOT EXISTS `certificaciones_profesional` (
  `id_certificacion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `nombre` varchar(150) NOT NULL,
  `numero_registro` varchar(60) DEFAULT NULL,
  `institucion` varchar(150) DEFAULT NULL,
  `id_archivo_profesional` int(10) unsigned DEFAULT NULL,
  `estado` enum('pendiente','validado','rechazado') NOT NULL DEFAULT 'pendiente',
  `fecha_vencimiento` date DEFAULT NULL,
  `fecha_registro` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_certificacion`),
  KEY `idx_certificaciones_perfil` (`id_perfil_profesional`),
  KEY `idx_certificaciones_archivo` (`id_archivo_profesional`),
  CONSTRAINT `fk_certificaciones_archivo` FOREIGN KEY (`id_archivo_profesional`) REFERENCES `archivos_profesional` (`id_archivo_profesional`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_certificaciones_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.comunas_cobertura_profesional
CREATE TABLE IF NOT EXISTS `comunas_cobertura_profesional` (
  `id_comuna_cobertura` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `comuna` varchar(100) NOT NULL,
  PRIMARY KEY (`id_comuna_cobertura`),
  UNIQUE KEY `uq_comuna_perfil` (`id_perfil_profesional`,`comuna`),
  CONSTRAINT `fk_comunas_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.contratos
CREATE TABLE IF NOT EXISTS `contratos` (
  `id_contrato` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `codigo_contrato` varchar(40) NOT NULL,
  `id_solicitud` int(10) unsigned NOT NULL,
  `id_propuesta` int(10) unsigned DEFAULT NULL,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `contrato_origen_id` int(10) unsigned DEFAULT NULL,
  `numero_apendice` int(10) unsigned NOT NULL DEFAULT 0,
  `fecha_creacion` datetime NOT NULL DEFAULT current_timestamp(),
  `fecha_inicio` datetime DEFAULT NULL,
  `fecha_termino` datetime DEFAULT NULL,
  `monto_acordado` decimal(10,2) NOT NULL,
  `estado` enum('pendiente','en_curso','finalizado','finalizado_con_inconvenientes','no_completado','cancelado') NOT NULL DEFAULT 'pendiente',
  PRIMARY KEY (`id_contrato`),
  UNIQUE KEY `uq_contratos_codigo` (`codigo_contrato`),
  UNIQUE KEY `uq_contratos_propuesta` (`id_propuesta`),
  UNIQUE KEY `uq_contrato_apendice` (`contrato_origen_id`,`numero_apendice`),
  KEY `idx_contratos_solicitud` (`id_solicitud`),
  KEY `idx_contratos_profesional` (`id_perfil_profesional`),
  KEY `idx_contratos_origen` (`contrato_origen_id`),
  CONSTRAINT `fk_contratos_origen` FOREIGN KEY (`contrato_origen_id`) REFERENCES `contratos` (`id_contrato`),
  CONSTRAINT `fk_contratos_profesional` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON UPDATE CASCADE,
  CONSTRAINT `fk_contratos_propuesta` FOREIGN KEY (`id_propuesta`) REFERENCES `propuestas` (`id_propuesta`),
  CONSTRAINT `fk_contratos_solicitud` FOREIGN KEY (`id_solicitud`) REFERENCES `solicitudes` (`id_solicitud`) ON UPDATE CASCADE,
  CONSTRAINT `chk_contrato_tipo` CHECK (`numero_apendice` = 0 and `contrato_origen_id` is null and `id_propuesta` is not null or `numero_apendice` > 0 and `contrato_origen_id` is not null),
  CONSTRAINT `chk_contrato_monto` CHECK (`monto_acordado` >= 0),
  CONSTRAINT `chk_contrato_fechas` CHECK (`fecha_termino` is null or `fecha_inicio` is null or `fecha_termino` >= `fecha_inicio`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.direcciones
CREATE TABLE IF NOT EXISTS `direcciones` (
  `id_direccion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_usuario` int(10) unsigned NOT NULL,
  `alias` varchar(50) DEFAULT NULL,
  `direccion` varchar(255) NOT NULL,
  `barrio` varchar(100) DEFAULT NULL,
  `departamento_torre` varchar(100) DEFAULT NULL,
  `latitud` decimal(10,7) DEFAULT NULL,
  `longitud` decimal(10,7) DEFAULT NULL,
  `es_principal` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_direccion`),
  KEY `idx_direcciones_usuario` (`id_usuario`),
  CONSTRAINT `fk_direcciones_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE,
  CONSTRAINT `chk_direccion_latitud` CHECK (`latitud` is null or `latitud` between -90 and 90),
  CONSTRAINT `chk_direccion_longitud` CHECK (`longitud` is null or `longitud` between -180 and 180)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.etiquetas_profesional
CREATE TABLE IF NOT EXISTS `etiquetas_profesional` (
  `id_etiqueta` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `etiqueta` varchar(40) NOT NULL,
  `orden` tinyint(3) unsigned NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_etiqueta`),
  UNIQUE KEY `uq_etiqueta_perfil` (`id_perfil_profesional`,`etiqueta`),
  CONSTRAINT `fk_etiquetas_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.evaluaciones
CREATE TABLE IF NOT EXISTS `evaluaciones` (
  `id_evaluacion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_contrato` int(10) unsigned NOT NULL,
  `id_evaluador` int(10) unsigned NOT NULL,
  `puntuacion_puntualidad` tinyint(3) unsigned NOT NULL,
  `puntuacion_calidad` tinyint(3) unsigned NOT NULL,
  `puntuacion_trato` tinyint(3) unsigned NOT NULL,
  `comentario` text DEFAULT NULL,
  `fecha_evaluacion` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_evaluacion`),
  UNIQUE KEY `uq_evaluacion_contrato` (`id_contrato`),
  KEY `fk_evaluaciones_evaluador` (`id_evaluador`),
  CONSTRAINT `fk_evaluaciones_contrato` FOREIGN KEY (`id_contrato`) REFERENCES `contratos` (`id_contrato`) ON UPDATE CASCADE,
  CONSTRAINT `fk_evaluaciones_evaluador` FOREIGN KEY (`id_evaluador`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE,
  CONSTRAINT `chk_evaluacion_puntualidad` CHECK (`puntuacion_puntualidad` between 1 and 5),
  CONSTRAINT `chk_evaluacion_calidad` CHECK (`puntuacion_calidad` between 1 and 5),
  CONSTRAINT `chk_evaluacion_trato` CHECK (`puntuacion_trato` between 1 and 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.mensajes
CREATE TABLE IF NOT EXISTS `mensajes` (
  `id_mensaje` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_solicitud` int(10) unsigned NOT NULL,
  `id_propuesta` int(10) unsigned DEFAULT NULL,
  `id_contrato` int(10) unsigned DEFAULT NULL,
  `id_emisor` int(10) unsigned NOT NULL,
  `contenido` text NOT NULL,
  `fecha_envio` datetime NOT NULL DEFAULT current_timestamp(),
  `leido` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id_mensaje`),
  KEY `fk_mensajes_propuesta` (`id_propuesta`),
  KEY `fk_mensajes_emisor` (`id_emisor`),
  KEY `idx_mensajes_solicitud_fecha` (`id_solicitud`,`fecha_envio`),
  KEY `idx_mensajes_contrato_fecha` (`id_contrato`,`fecha_envio`),
  CONSTRAINT `fk_mensajes_contrato` FOREIGN KEY (`id_contrato`) REFERENCES `contratos` (`id_contrato`) ON UPDATE CASCADE,
  CONSTRAINT `fk_mensajes_emisor` FOREIGN KEY (`id_emisor`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE,
  CONSTRAINT `fk_mensajes_propuesta` FOREIGN KEY (`id_propuesta`) REFERENCES `propuestas` (`id_propuesta`) ON UPDATE CASCADE,
  CONSTRAINT `fk_mensajes_solicitud` FOREIGN KEY (`id_solicitud`) REFERENCES `solicitudes` (`id_solicitud`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.notificaciones
CREATE TABLE IF NOT EXISTS `notificaciones` (
  `id_notificacion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_usuario` int(10) unsigned NOT NULL,
  `titulo` varchar(150) NOT NULL,
  `mensaje` text NOT NULL,
  `tipo` varchar(50) NOT NULL,
  `leida` tinyint(1) NOT NULL DEFAULT 0,
  `fecha_creacion` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_notificacion`),
  KEY `idx_notificaciones_usuario_leida_fecha` (`id_usuario`,`leida`,`fecha_creacion`),
  CONSTRAINT `fk_notificaciones_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.notificaciones_profesional
CREATE TABLE IF NOT EXISTS `notificaciones_profesional` (
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `alertas_urgencia` tinyint(1) NOT NULL DEFAULT 0,
  `fecha_actualizacion` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id_perfil_profesional`),
  CONSTRAINT `fk_notificaciones_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.perfiles_profesional
CREATE TABLE IF NOT EXISTS `perfiles_profesional` (
  `id_perfil_profesional` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_usuario` int(10) unsigned NOT NULL,
  `tipo_profesional` enum('certificado','experiencia') NOT NULL,
  `nombre_publico` varchar(100) NOT NULL,
  `especialidad` varchar(100) NOT NULL,
  `descripcion` text DEFAULT NULL,
  `anos_experiencia` varchar(30) DEFAULT NULL,
  `tarifa_visita` int(10) unsigned DEFAULT NULL,
  `tarifa_urgencia` int(10) unsigned DEFAULT NULL,
  `radio_cobertura_km` tinyint(3) unsigned DEFAULT NULL,
  `estado_verificacion` enum('pendiente','verificado','rechazado') NOT NULL DEFAULT 'pendiente',
  `fecha_actualizacion` datetime DEFAULT NULL ON UPDATE current_timestamp(),
  PRIMARY KEY (`id_perfil_profesional`),
  UNIQUE KEY `uq_perfil_profesional_usuario` (`id_usuario`),
  CONSTRAINT `fk_perfil_profesional_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE,
  CONSTRAINT `chk_perfil_radio_cobertura` CHECK (`radio_cobertura_km` is null or `radio_cobertura_km` in (3,5,8,10))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.perfiles_vecino
CREATE TABLE IF NOT EXISTS `perfiles_vecino` (
  `id_perfil_vecino` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_usuario` int(10) unsigned NOT NULL,
  `descripcion` text DEFAULT NULL,
  PRIMARY KEY (`id_perfil_vecino`),
  UNIQUE KEY `uq_perfil_vecino_usuario` (`id_usuario`),
  CONSTRAINT `fk_perfil_vecino_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.privacidad_profesional
CREATE TABLE IF NOT EXISTS `privacidad_profesional` (
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `mostrar_whatsapp` tinyint(1) NOT NULL DEFAULT 0,
  `ocultar_correo` tinyint(1) NOT NULL DEFAULT 1,
  `fecha_actualizacion` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id_perfil_profesional`),
  CONSTRAINT `fk_privacidad_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.propuestas
CREATE TABLE IF NOT EXISTS `propuestas` (
  `id_propuesta` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_solicitud` int(10) unsigned NOT NULL,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `monto` decimal(10,2) NOT NULL,
  `duracion_estimada` varchar(100) DEFAULT NULL,
  `disponibilidad` varchar(150) DEFAULT NULL,
  `mensaje` text NOT NULL,
  `condiciones` text DEFAULT NULL,
  `estado` enum('pendiente','aceptada','rechazada','retirada') NOT NULL DEFAULT 'pendiente',
  `fecha_envio` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_propuesta`),
  KEY `idx_propuestas_solicitud_estado` (`id_solicitud`,`estado`),
  KEY `idx_propuestas_profesional` (`id_perfil_profesional`),
  CONSTRAINT `fk_propuestas_profesional` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON UPDATE CASCADE,
  CONSTRAINT `fk_propuestas_solicitud` FOREIGN KEY (`id_solicitud`) REFERENCES `solicitudes` (`id_solicitud`) ON UPDATE CASCADE,
  CONSTRAINT `chk_propuesta_monto` CHECK (`monto` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.respuestas_evaluacion
CREATE TABLE IF NOT EXISTS `respuestas_evaluacion` (
  `id_respuesta` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_evaluacion` int(10) unsigned NOT NULL,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `respuesta` text NOT NULL,
  `fecha_respuesta` datetime NOT NULL DEFAULT current_timestamp(),
  `estado` enum('publicada','reportada','oculta') NOT NULL DEFAULT 'publicada',
  PRIMARY KEY (`id_respuesta`),
  UNIQUE KEY `uq_respuesta_evaluacion` (`id_evaluacion`),
  KEY `fk_respuestas_evaluacion_profesional` (`id_perfil_profesional`),
  CONSTRAINT `fk_respuestas_evaluacion_evaluacion` FOREIGN KEY (`id_evaluacion`) REFERENCES `evaluaciones` (`id_evaluacion`) ON UPDATE CASCADE,
  CONSTRAINT `fk_respuestas_evaluacion_profesional` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.sesiones
CREATE TABLE IF NOT EXISTS `sesiones` (
  `id_sesion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_usuario` int(10) unsigned NOT NULL,
  `token_hash` char(64) NOT NULL,
  `fecha_creacion` datetime NOT NULL DEFAULT current_timestamp(),
  `fecha_expiracion` datetime NOT NULL,
  `fecha_revocacion` datetime DEFAULT NULL,
  PRIMARY KEY (`id_sesion`),
  UNIQUE KEY `uq_sesiones_token` (`token_hash`),
  KEY `idx_sesiones_usuario` (`id_usuario`),
  KEY `idx_sesiones_expiracion` (`fecha_expiracion`),
  CONSTRAINT `fk_sesiones_usuario` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id_usuario`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.solicitudes
CREATE TABLE IF NOT EXISTS `solicitudes` (
  `id_solicitud` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `codigo_solicitud` varchar(30) NOT NULL,
  `id_vecino` int(10) unsigned NOT NULL,
  `id_direccion` int(10) unsigned NOT NULL,
  `direccion_servicio` varchar(255) NOT NULL,
  `departamento_torre_servicio` varchar(100) DEFAULT NULL,
  `latitud_servicio` decimal(10,7) DEFAULT NULL,
  `longitud_servicio` decimal(10,7) DEFAULT NULL,
  `categoria` varchar(100) NOT NULL,
  `descripcion` text NOT NULL,
  `presupuesto_minimo` decimal(10,2) DEFAULT NULL,
  `presupuesto_maximo` decimal(10,2) DEFAULT NULL,
  `fecha_solicitada` datetime DEFAULT NULL,
  `radio_busqueda` tinyint(3) unsigned NOT NULL DEFAULT 3,
  `urgencia` tinyint(1) NOT NULL DEFAULT 0,
  `estado` enum('publicada','en_negociacion','contratada','cerrada','cancelada') NOT NULL DEFAULT 'publicada',
  `fecha_creacion` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_solicitud`),
  UNIQUE KEY `uq_solicitudes_codigo` (`codigo_solicitud`),
  KEY `fk_solicitudes_direccion` (`id_direccion`),
  KEY `idx_solicitudes_vecino` (`id_vecino`),
  KEY `idx_solicitudes_estado_categoria` (`estado`,`categoria`),
  KEY `idx_solicitudes_ubicacion` (`latitud_servicio`,`longitud_servicio`),
  CONSTRAINT `fk_solicitudes_direccion` FOREIGN KEY (`id_direccion`) REFERENCES `direcciones` (`id_direccion`) ON UPDATE CASCADE,
  CONSTRAINT `fk_solicitudes_vecino` FOREIGN KEY (`id_vecino`) REFERENCES `usuarios` (`id_usuario`) ON UPDATE CASCADE,
  CONSTRAINT `chk_solicitud_presupuesto` CHECK ((`presupuesto_minimo` is null or `presupuesto_minimo` >= 0) and (`presupuesto_maximo` is null or `presupuesto_maximo` >= 0) and (`presupuesto_minimo` is null or `presupuesto_maximo` is null or `presupuesto_minimo` <= `presupuesto_maximo`)),
  CONSTRAINT `chk_solicitud_radio` CHECK (`radio_busqueda` between 1 and 5),
  CONSTRAINT `chk_solicitud_latitud` CHECK (`latitud_servicio` is null or `latitud_servicio` between -90 and 90),
  CONSTRAINT `chk_solicitud_longitud` CHECK (`longitud_servicio` is null or `longitud_servicio` between -180 and 180)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.usuarios
CREATE TABLE IF NOT EXISTS `usuarios` (
  `id_usuario` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `nombre` varchar(150) NOT NULL,
  `apellido` varchar(150) DEFAULT NULL,
  `correo` varchar(150) NOT NULL,
  `telefono` varchar(20) NOT NULL,
  `contrasena_hash` varchar(255) NOT NULL,
  `rol` enum('vecino','profesional','admin') NOT NULL,
  `estado` enum('activo','pendiente','bloqueado') NOT NULL DEFAULT 'pendiente',
  `fecha_registro` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id_usuario`),
  UNIQUE KEY `uq_usuarios_correo` (`correo`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

-- Volcando estructura para tabla vecired.verificaciones_profesional
CREATE TABLE IF NOT EXISTS `verificaciones_profesional` (
  `id_verificacion` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `id_perfil_profesional` int(10) unsigned NOT NULL,
  `rut` varchar(12) DEFAULT NULL,
  `tipo_comprobante` varchar(100) DEFAULT NULL,
  `institucion` varchar(150) DEFAULT NULL,
  `registro_publico` varchar(500) DEFAULT NULL,
  `referencia1_nombre` varchar(150) DEFAULT NULL,
  `referencia1_contacto` varchar(150) DEFAULT NULL,
  `referencia1_trabajo` varchar(150) DEFAULT NULL,
  `referencia2_nombre` varchar(150) DEFAULT NULL,
  `referencia2_contacto` varchar(150) DEFAULT NULL,
  `referencia2_trabajo` varchar(150) DEFAULT NULL,
  `portafolio` varchar(500) DEFAULT NULL,
  `fecha_registro` datetime DEFAULT current_timestamp(),
  PRIMARY KEY (`id_verificacion`),
  UNIQUE KEY `uq_verificacion_perfil` (`id_perfil_profesional`),
  CONSTRAINT `fk_verificacion_perfil` FOREIGN KEY (`id_perfil_profesional`) REFERENCES `perfiles_profesional` (`id_perfil_profesional`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- La exportación de datos fue deseleccionada.

/*!40103 SET TIME_ZONE=IFNULL(@OLD_TIME_ZONE, 'system') */;
/*!40101 SET SQL_MODE=IFNULL(@OLD_SQL_MODE, '') */;
/*!40014 SET FOREIGN_KEY_CHECKS=IFNULL(@OLD_FOREIGN_KEY_CHECKS, 1) */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40111 SET SQL_NOTES=IFNULL(@OLD_SQL_NOTES, 1) */;
