-- Datos de ejemplo (los textos de la portada actual + valores ficticios marcados "Ejemplo").
BEGIN;

INSERT INTO iglesia (nombre, lema, mision, vision)
VALUES ('Linaje Bendito',
        'Un estilo de vida hecho iglesia',
        'Somos diferentes historias, una misma familia y un mismo propósito: seguir a Jesús',
        'Ejemplo: visión de la iglesia');

INSERT INTO campus (nombre, slug, ciudad, es_principal, estado)
VALUES ('Campus Central', 'central', 'Ejemplo', true, 'publicado');

INSERT INTO tipo_reunion (nombre) VALUES ('Culto dominical'), ('Reunión de jóvenes');

INSERT INTO ministerio (nombre, slug, resumen, publico_objetivo, estado)
VALUES ('Alabanza', 'alabanza', 'Ejemplo: equipo de adoración', 'Músicos y cantantes', 'publicado'),
       ('Jóvenes',  'jovenes',  'Ejemplo: comunidad juvenil',  '15 a 25 años',        'publicado');

INSERT INTO ministerio_campus SELECT m.id, c.id FROM ministerio m, campus c;

INSERT INTO horario_reunion (campus_id, tipo_reunion_id, dia_semana, hora_inicio, hora_fin, modalidad)
SELECT c.id, t.id, 7, '10:00', '12:00', 'hibrida'
FROM campus c, tipo_reunion t WHERE t.nombre = 'Culto dominical';

INSERT INTO persona (nombre, apellidos, slug, estado)
VALUES ('Ejemplo', 'Pastor', 'ejemplo-pastor', 'publicado');

INSERT INTO cargo (persona_id, titulo, orden)
SELECT id, 'Pastor principal', 1 FROM persona WHERE slug = 'ejemplo-pastor';

INSERT INTO red_social (tipo, url) VALUES ('youtube', 'https://www.youtube.com/');

COMMIT;
