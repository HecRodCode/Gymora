# Gymora

App móvil en Flutter para organizar mi entrenamiento y ver con datos si estoy avanzando.

## Puntos clave

1. **Seguimiento del entrenamiento:** un calendario con los días que voy al gym, qué hago cada día y cómo se hace.
2. **Progreso físico:** mi peso y mi avance mes a mes con fotos.
3. **Fácil de usar:** una app ordenada, con gráficas de barras para ver la información de forma visual.

## Pantallas

### Hoy
- Rutina del día.
- Registro de series, repeticiones y peso levantado.
- Cada serie sale con el peso de la última vez.

### Calendario
- Planear los días de entrenamiento (4 por semana).
- Ver cuáles cumplí y qué hice en cada uno.

### Progreso
- Peso corporal, anotado una o dos veces por semana, en condiciones parecidas. La gráfica muestra el promedio.
- Fotos cada mes (frente, lado y espalda), con la misma luz y distancia.
- Comparación entre dos meses.
- Gráficas de barras: días cumplidos y peso levantado por ejercicio.

### Ejercicios
- Imágenes en orden.
- Pasos para hacerlo bien y errores comunes.
- Músculos que trabaja.

## Tecnologías

| Parte | Herramienta |
|---|---|
| App móvil | Flutter |
| Base de datos y login | Supabase (PostgreSQL y Auth) |
| Fotos | Supabase Storage, en un bucket privado |
| Catálogo de ejercicios | [free-exercise-db](https://github.com/yuhonas/free-exercise-db) (dominio público, instrucciones en inglés) |
| Ilustraciones | [Open Exercise Illustrations](https://github.com/hitmanrepo/open-exercise-illustrations) (CC0), con los colores de Gymora y el músculo marcado |

Las tablas llevan RLS para que cada usuario vea solo sus datos. Las fotos tienen sus propias políticas de acceso en Storage.

## Primera versión

Está lista cuando pueda:

- [ ] Planear la semana.
- [ ] Ver cómo se hace cada ejercicio de mi rutina.
- [ ] Registrar un entrenamiento completo.
- [ ] Anotar mi peso.
- [ ] Subir mis fotos del mes.
- [ ] Ver las gráficas.

## Para después

- Modelo 3D con los músculos.
- Coach con IA.
- Registro de comida y proteína.
