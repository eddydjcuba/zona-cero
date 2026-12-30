# ZC-03 · Paso Norte

Base 855290f. Godot 4.6.3 Windows x64, Compatibility con ANGLE sobre Microsoft Basic Render Driver. Captura interna de 1280 × 720. Cada lámina muestra arriba la base y abajo la propuesta. Se usó la misma cámara en cada par.

| Perfil | 7 m | 14 m |
|---|---|---|
| Bajo | [Cerca](Bajo7.jpg) | [General](Bajo14.jpg) |
| Ultra | [Cerca](Ultra7.jpg) | [General](Ultra14.jpg) |

Ejecutar tests/ground_items.gd con ZC03_FRAMES apuntando a un directorio existente, --windowed --resolution 960x540 --no-focus --audio-driver Dummy --rendering-method gl_compatibility y argumentos de usuario --bajo o --ultra. La referencia usa el mismo ensayo con --baseline sobre 855290f. El cambio no modifica las coordenadas de world.gd. La simulación y el aviso de E eligen la misma caja de munición que lleva el único indicador.

## Medición de diez salidas y retornos por perfil

Cada muestra incluye dos esperas de fotograma. Percentiles por rango superior en milisegundos. La memoria es el pico estático de Godot en bytes. Estos resultados con renderizado por software no predicen los FPS en una GPU dedicada.

| Serie | Nodos | Total ms | P50 | P95 | P99 | Máx | Memoria |
|---|---|---:|---:|---:|---:|---:|---:|
| Bajo antes | 1448 → 1448 | 1158,377 | 117,788 | 131,144 | 131,144 | 131,144 | 86875169 |
| Bajo después | 1448 → 1448 | 1156,871 | 116,893 | 125,017 | 125,017 | 125,017 | 86881441 |
| Ultra antes | 3060 → 3060 | 6335,219 | 672,044 | 757,900 | 757,900 | 757,900 | 113335250 |
| Ultra después | 3060 → 3060 | 5306,419 | 551,817 | 592,677 | 592,677 | 592,677 | 113162110 |

Pasaron 39 pruebas por perfil con comprobación de vértices en coordenadas globales, recogida en ambos sentidos del umbral, pared, liberación y doble sincronización. Las pruebas de catálogo, HUD de saqueo, controles de saqueo, simulación y ENet pasaron.

## Windows

Importación en un árbol nuevo, exportación Windows Desktop de lanzamiento y ejecución desde otra carpeta con --guest --training. El primer ensayo en Bahía reveló que la raíz estaba ocupada cuando se adjuntaba el esqueleto auxiliar. Se adjunta al personaje antes del muestreo y se libera inmediatamente después. Las pruebas de instalación y actualización desde 855290f iniciaron el mapa y terminaron con código 0 tras 18 fotogramas sin errores. Se incluyeron los siete modelos de suelo y ocho archivos de licencias. El paquete actualizado coincide con el nuevo.

- SHA-256 EXE 91724F15024A3A545E28CCD83134403D31CE2323A38E51C95E4DFA282F732AB6
- SHA-256 PCK 4E5258FA7DA5D6350581AACDF02C51F0802C20110BB87196B6691E5E1C43049E
