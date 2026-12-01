<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3-Coder-30B-A3B-Instruct Q4_K_M en RTX 3060

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Este registro corresponde a una primera corrida de partida y sus datos pueden cambiar en cualquier momento conforme avance el afinamiento.

El 30 de noviembre de 2026 se sirvió `Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf` en `llama-server` usando el perfil CUDA F LAN de Qwen3.6 como punto de partida. La primera solicitud procesó **1 498 tokens de entrada a 63,34 tokens/s**. Una segunda solicitud registró **16,74 tokens/s de generación** a los 452 tokens en una lectura parcial. El afinamiento específico de este modelo queda pendiente. [Ficha del modelo base](https://huggingface.co/Qwen/Qwen3-Coder-30B-A3B-Instruct)

## Comando utilizado

<img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Se ejecutó en el CMD de Windows 11 desde una sesión SSH abierta en Fedora 45, con el binario CUDA del equipo de la bitácora y su RTX 3060 de 12 GB. Se conservaron los parámetros del perfil de Qwen3.6, incluido el contexto de 64 000 tokens. El GGUF de Qwen3-Coder se sirve como modelo de texto, así que el bloque prescinde del proyector multimodal. [Perfil de referencia de Qwen3.6](Qwen3.6-35B-A3B-CUDA-F-LAN.md)

```cmd
cd /d "C:\IA\llama.cpp\build-cuda\bin\Release"

llama-server.exe ^
  -m "C:\IA\Modelos\Qwen3-Coder-30B-A3B\Qwen3-Coder-30B-A3B-Instruct-Q4_K_M.gguf" ^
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
  --load-mode mmap ^
  --spec-type none
```

<img src="assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> El log confirmó el modelo cargado y la escucha en `0.0.0.0:8080`. El acceso desde otro equipo usa la IPv4 del servidor Windows. [Configuración de acceso LAN](Qwen3.6-35B-A3B-CUDA-F-LAN.md#acceso-desde-la-lan)

## Primera medición

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Lecturas preliminares registradas:

| Solicitud | Procesamiento del prompt | Generación | Alcance |
| --- | --- | --- | --- |
| `task 0` | 63,34 tokens/s, 1 498 tokens en 23,65 s | 15,84 tokens/s según el servidor, con 24 tokens contabilizados en 1,45 s | Resumen final. 1 522 tokens contabilizados en 25,10 s. |
| `task 25` | Slot seleccionado por similitud de prefijo de 0,939 | 17,17 tokens/s a los 100 tokens y 16,74 tokens/s a los 452 | Lecturas parciales de `tg`. |

```text
task 0 | prompt eval time = 23648.52 ms / 1498 tokens (15.79 ms per token, 63.34 tokens per second)
task 0 |        eval time =  1451.58 ms /   24 tokens (63.11 ms per token, 15.84 tokens per second)
task 0 |       total time = 25100.10 ms / 1522 tokens
task 25 | n_gen = 100, tg = 17.17 t/s, tg_3s = 17.35 t/s
task 25 | n_gen = 452, tg = 16.74 t/s, tg_3s = 16.55 t/s
```

En los registros disponibles, Qwen3-Coder procesó el prompt a mayor velocidad y generó a menor velocidad que Qwen3.6 sin MTP, que había marcado 40,96 y 20,74 tokens/s, respectivamente. Se usaron solicitudes y longitudes distintas. Los 64 000 tokens corresponden al contexto configurado. [Registro de Qwen3.6 sin MTP](Qwen3.6-35B-A3B-CUDA-F-LAN.md#rendimiento-y-decisión-sobre-mtp)

## Observaciones para el afinamiento

- <img src="assets/icons/fa-flask.svg" width="14" height="14" align="absmiddle" alt=""> El arranque mostró `tensor overrides to CPU are used with mmap enabled`, lo que indica asignación de tensores a CPU. El cambio sugerido a `--load-mode none` ya produjo un fallo de inicialización CUDA en una prueba anterior con Qwen3.5. [Registro de memoria de Qwen3.5](Qwen3.5-35B-A3B-CUDA-F.md#qué-mostró-el-registro-de-memoria)
- <img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Qwen3-Coder aplica atención completa en sus 48 capas. Qwen3.6 combina 10 capas de atención completa con 30 de atención lineal. A 64 000 tokens con K y V en `q8_0`, la caché KV de atención completa se estima en aproximadamente 3,1 GiB para Qwen3-Coder y 0,65 GiB para Qwen3.6. La estimación es de memoria total de la caché KV. Una caché mayor puede ocupar más VRAM y dejar menos margen para los pesos bajo `--fit`. [Configuración de Qwen3-Coder](https://huggingface.co/Qwen/Qwen3-Coder-30B-A3B-Instruct/blob/main/config.json) · [Configuración de Qwen3.6](https://huggingface.co/Qwen/Qwen3.6-35B-A3B/blob/main/config.json)
- <img src="assets/icons/clock-history.svg" width="15" height="15" align="absmiddle" alt=""> Quedan pendientes el `eval time` final de `task 25`, los tamaños de los búferes de pesos y de KV por dispositivo y una comparación con el mismo prompt, límite de salida y estado de caché. Esos datos permitirán evaluar cuánto influyó el reparto CPU/GPU.
