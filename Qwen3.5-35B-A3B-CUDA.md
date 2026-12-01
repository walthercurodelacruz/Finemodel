<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3.5-35B-A3B Q4_K_M en RTX 3060

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Estos apuntes reflejan el estado actual de las pruebas y pueden cambiar en cualquier momento conforme avancen los ajustes y mediciones.

El perfil CUDA ejecuta `Qwen3.5-35B-A3B-Q4_K_M.gguf` en `llama-server` con disponibilidad LAN (`--host 0.0.0.0`) y pesos repartidos entre la RTX 3060 y el equipo anfitrión. El 29 de noviembre de 2026 completó una respuesta de **7 780 tokens a 24,63 tokens/s** tras procesar **1 364 tokens de entrada a 46,31 tokens/s**. La corrida inicial se hizo en Windows 11 con CUDA, Ryzen 5 5600XT, **12 GB de VRAM (RTX 3060)**, **32 GB de RAM** y `llama.cpp` build `b12621` (`e50c254a2`).

El mismo perfil también funcionó en la configuración actual de pruebas con **16 GB de RAM y 12 GB de VRAM**, llegando al límite de la memoria disponible (`mmap` desde disco). Ver [configuración de acceso LAN](Qwen3.6-35B-A3B-CUDA.md#acceso-desde-la-lan).

## Archivos y shell

<img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda el GGUF en `C:\IA\Modelos\Qwen3.5-35B-A3B-Q4_K_M.gguf`. El archivo es de Unsloth y ocupa unos 22 GB en disco (20,49 GiB según el registro original). [GGUF Q4_K_M en Hugging Face](https://huggingface.co/unsloth/Qwen3.5-35B-A3B-GGUF/blob/main/Qwen3.5-35B-A3B-Q4_K_M.gguf)

Pega el comando de arranque en CMD con `llama-server.exe` ya compilado para CUDA. Ajusta las rutas de binarios y modelo a tu instalación. [Requisitos comunes](README.md#antes-de-pegar-un-comando)

## Comando del perfil CUDA (con acceso LAN)

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3.5-35B-A3B-Q4_K_M.gguf" ^
  --host 0.0.0.0 ^
  --port 8080 ^
  --threads 6 ^
  --threads-batch 6 ^
  --ctx-size 64000 ^
  --batch-size 2048 ^
  --ubatch-size 512 ^
  --fit on ^
  --fit-target 1024 ^
  --flash-attn auto ^
  --cache-type-k q8_0 ^
  --cache-type-v q8_0 ^
  --parallel 1 ^
  --cache-ram 2048 ^
  --load-mode mmap
```

## Qué aporta cada ajuste

<img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Desglose de los parámetros empleados en el perfil:

| Ajuste | Función en el perfil |
| --- | --- |
| `--threads 6` y `--threads-batch 6` | Seis hilos de CPU para generación y seis para procesar lotes. Los ensayos con 4 y 8 hilos de generación quedaron por debajo en las muestras disponibles. |
| `--batch-size 2048` y `--ubatch-size 512` | Límite lógico del lote y máximo del microlote físico. Pasar el microlote de 256 a 512 fue el cambio de CUDA A a CUDA F. |
| `--fit on` y `--fit-target 1024` | Permiten que llama.cpp ajuste la ubicación de los pesos usando la VRAM disponible. El margen objetivo es 1 024 MiB en GPU y el contexto se fija explícitamente. |
| `--ctx-size 64000` y `--parallel 1` | Configuran una ventana de 64 000 tokens y un solo slot de inferencia. |
| `--cache-type-k q8_0` y `--cache-type-v q8_0` | Cuantizan K y V para reducir el tamaño de la caché KV frente a F16. `--flash-attn auto` deja la selección de Flash Attention al backend. |
| `--cache-ram 2048` | Fija un límite de 2 048 MiB para la caché de prompts del servidor en RAM. |
| `--load-mode mmap` | Mapea el archivo GGUF en memoria. Windows puede traer páginas del archivo desde disco a medida que se necesitan. Si vuelven a leerse durante la generación, el rendimiento puede bajar. |

Consulta el manual para ver los detalles de las opciones del servidor. [Manual de llama-server](https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md)

## Cómo comprobar el arranque y medir

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Abre el chat local cuando el modelo termine de cargar y envía un prompt para comprobar que genera una respuesta completa. [Chat local](http://127.0.0.1:8080)

Para ver la VRAM total ocupada, abre otra consola y toma muestras mientras se ejecuta la consulta. La bitácora registró entre 11 065 y 11 110 MiB de VRAM ocupada en las muestras CUDA, incluidos los demás procesos que usaban la GPU.

```cmd
nvidia-smi -l 1
```

Al finalizar guarda `prompt eval time` para la entrada y `eval time` para la generación. Este fue el resumen de CUDA F.

```text
prompt eval time = 29451.61 ms / 1364 tokens (21.59 ms per token, 46.31 tokens per second)
eval time        = 315893.16 ms / 7780 tokens (40.61 ms per token, 24.63 tokens per second)
total time       = 345344.77 ms / 9144 tokens
```

El informe contabilizó 9 144 tokens entre entrada y salida en 345,34 s. El rendimiento con 32 K a 64 K tokens realmente ocupados queda pendiente de medir.

### Historial de ajustes CUDA

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Registro comparativo de pruebas realizadas:

| Prueba | Cambio | Prompt (tokens/s) | Generación (tokens/s) | Resultado |
| --- | --- | ---: | ---: | --- |
| A | Microlote 256, hilos 6/6 | 42,59 | 24,02 | Respuesta de 317 tokens. |
| B | `--load-mode none` | — | — | Fallo de inicialización CUDA. |
| C | `--n-cpu-moe 99` | ~14,09 | ~8,15 | Lectura parcial a 192 tokens. |
| D | Hilos 4/6, microlote 256 | ~39,89 | ~23,45 | Lectura parcial a 321 tokens. |
| E | Hilos 8/6, microlote 256 | ~38,14 | ~22,38 | Lectura parcial a 470 tokens. |
| F | Microlote 512, hilos 6/6 | **46,31** | **24,63** | Respuesta completa de 7 780 tokens. |

CUDA F obtuvo la mayor tasa de prompt registrada. Para comprobar cuánto aporta el microbatch, repite A y F con el mismo prompt, el mismo límite de salida y el mismo estado de caché. Compara las líneas de tiempos finales, ya que los contadores `n_gen` y `tg` pueden reflejar una medición en curso.

### Qué mostró el registro de memoria

<img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> El diagnóstico detallado se hizo con **CUDA A (`--ubatch-size 256`)** y `-lv 4`. El log indicó `offloaded 41/41 layers to GPU` y a la vez `26 overflowing`, con tensores de esas capas ubicados en el anfitrión. Reportó 9 157,26 MiB en el buffer de pesos CUDA y unos 11 828 MiB atribuibles a pesos en el anfitrión. La cifra del anfitrión incluye memoria mapeada y se debe distinguir del total de RAM física ocupada. Para ese arranque, la caché KV CUDA fue de 664,06 MiB, el estado recurrente de 62,81 MiB y el buffer de cómputo de 245,26 MiB. Flash Attention quedó habilitado. Las asignaciones exactas de CUDA F quedan pendientes de un diagnóstico equivalente.

Al cambiar a `--load-mode none` apareció `CUDA error: shared object initialization failed` antes de generar tokens. Volver a `mmap` recuperó el funcionamiento. La causa raíz quedó pendiente de diagnóstico. La prueba con `--n-cpu-moe 99` dejó la generación en torno a 8,15 tokens/s, por lo que CUDA F conserva el reparto automático.
