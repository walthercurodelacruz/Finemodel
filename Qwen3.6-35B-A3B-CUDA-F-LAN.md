<img src="assets/icons/arrow-left.svg" width="14" height="14" align="absmiddle" alt=""> [Volver al índice](README.md)

# <img src="assets/icons/gpu-card.svg" width="24" height="24" align="absmiddle" alt=""> Qwen3.6-35B-A3B UD-Q4_K_XL en RTX 3060

> [!NOTE]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="15" height="15" align="absmiddle" alt=""> **Nota en desarrollo constante:** Estos apuntes reflejan el estado actual de las pruebas y pueden cambiar en cualquier momento conforme avancen los ajustes y mediciones.

Este perfil sirve `Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf` con el proyector `mmproj-F16.gguf` para admitir imágenes y con la decodificación especulativa desactivada. La bitácora del 29 de noviembre de 2026 registra **40,96 tokens/s de prompt y 20,74 tokens/s de generación** en una corrida parcial sin MTP. Se usó Windows 11, Ryzen 5 5600XT, RTX 3060 de 12 GB, **32 GB de RAM** y `llama.cpp` build `b12621` (`e50c254a2`). El perfil documenta el acceso por LAN y queda pendiente probar la conexión desde otro equipo.

El mismo perfil también funcionó con **16 GB de RAM**, llegando al límite de la memoria disponible.

## Archivos y shell

<img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Guarda ambos archivos de Unsloth en `C:\IA\Modelos\qwen36-UD-Q4_K_XL\`. El proyector debe corresponder al mismo modelo.

- Pesos `Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf`, unos 22,4 GB en disco. [GGUF UD-Q4_K_XL](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-GGUF/blob/main/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf)
- Proyector `mmproj-F16.gguf`, unos 899 MB en disco. [Proyector F16](https://huggingface.co/unsloth/Qwen3.6-35B-A3B-GGUF/blob/main/mmproj-F16.gguf)

Pega el comando de arranque en CMD con `llama-server.exe` ya compilado para CUDA. Ajusta las rutas de binarios, modelo y proyector a tu instalación. [Requisitos comunes](README.md#antes-de-pegar-un-comando)

## Comando del perfil CUDA F LAN

```cmd
cd /d C:\IA\llama.cpp\build-cuda\bin\Release

llama-server.exe ^
  -m "C:\IA\Modelos\qwen36-UD-Q4_K_XL\Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf" ^
  --mmproj "C:\IA\Modelos\qwen36-UD-Q4_K_XL\mmproj-F16.gguf" ^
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

## Qué aporta cada ajuste

<img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Desglose de los parámetros empleados en el perfil:

| Ajuste | Función en el perfil |
| --- | --- |
| `--mmproj ...\mmproj-F16.gguf` | Carga el proyector para procesar imágenes junto con el texto. |
| `--spec-type none` | Desactiva la decodificación especulativa, incluida la variante MTP (predicción de múltiples tokens). |
| `--threads 6` y `--threads-batch 6` | Seis hilos de CPU para generación y seis para procesar lotes. |
| `--batch-size 2048` y `--ubatch-size 512` | Límite lógico del lote de 2 048 tokens y máximo físico de 512 por microlote. |
| `--fit on` y `--fit-target 1024` | Ajustan el reparto de los pesos según la VRAM disponible, con un margen objetivo de 1 024 MiB. |
| `--ctx-size 64000` y `--parallel 1` | Configuran la ventana de 64 000 tokens con un solo slot de inferencia. |
| `--cache-type-k q8_0` y `--cache-type-v q8_0` | Reducen el tamaño de la caché KV frente a F16. `--flash-attn auto` deja la selección de Flash Attention al backend. |
| `--cache-ram 2048` y `--load-mode mmap` | Limitan la caché de prompts a 2 048 MiB en RAM y mapean el GGUF en memoria. |

El perfil mantiene `mmap` y el reparto automático. El antecedente de fallo CUDA con `--load-mode none` y la caída de rendimiento con `--n-cpu-moe 99` corresponden a las [pruebas con Qwen3.5](Qwen3.5-35B-A3B-CUDA-F.md#historial-de-ajustes-cuda). [Manual de llama-server](https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md)

## Verificación local

<img src="assets/icons/check-circle-fill.svg" width="16" height="16" align="absmiddle" alt=""> Abre el chat local cuando el modelo termine de cargar y comprueba que responda a texto. Para verificar el proyector, adjunta una imagen pequeña con un objeto fácil de reconocer y pide que lo describa. [Chat local](http://127.0.0.1:8080)

## Acceso desde la LAN

<img src="assets/icons/router.svg" width="16" height="16" align="absmiddle" alt=""> El perfil escucha en todas las interfaces IPv4. Usa una red privada de confianza. Desde **CMD como administrador**, aplica una vez esta regla de entrada para TCP 8080 en el perfil privado y desde la subred local. [Documentación de netsh advfirewall](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netsh-advfirewall)

```cmd
netsh advfirewall firewall add rule name="LlamaCPP Server LAN" dir=in action=allow protocol=TCP localport=8080 profile=private remoteip=localsubnet
```

En el equipo servidor, ejecuta el siguiente comando y toma la IPv4 del adaptador conectado a la LAN. [Documentación de ipconfig](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig)

```cmd
ipconfig
```

Desde otro equipo de la LAN, reemplaza `IP-DEL-SERVIDOR` por esa IPv4. Abre el chat en `http://IP-DEL-SERVIDOR:8080`. La URL base para clientes compatibles con OpenAI es `http://IP-DEL-SERVIDOR:8080/v1`.

Este comando LAN sirve HTTP sin autenticación. Mantén el puerto en la red privada, sin redirección desde Internet.

## Rendimiento y decisión sobre MTP

<img src="assets/icons/fa-flask.svg" width="15" height="15" align="absmiddle" alt=""> Comparativa registrada hasta el momento:

| Configuración | Prompt (tokens/s) | Generación (tokens/s) | Alcance del registro |
| --- | ---: | ---: | --- |
| Sin MTP | **40,96** | **20,74** | Medición parcial. |
| MTP con propuestas de dos tokens | 33,18 | 21,17 | 11 071 tokens generados y 82,54 % de aceptación de propuestas. |

En el ensayo con MTP, el código generado para un sistema solar dejó una escena negra o incompleta. Se conservó `--spec-type none` para priorizar el funcionamiento del código en el perfil de referencia. La relación entre MTP y ese resultado, así como la diferencia de velocidad, requieren corridas comparables con el mismo prompt y límite de salida. En el registro se reportaron advertencias de tensores `blk.40` ignorados al desactivar MTP.

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Para medir otra corrida, guarda los tiempos finales de prompt y generación, la cantidad de tokens, si incluiste una imagen y si la consulta terminó. Los 64 000 tokens son el contexto configurado y queda pendiente medir una sesión que lo ocupe por completo. En otra ventana de CMD puedes observar muestras de VRAM total mientras se ejecuta la consulta.

```cmd
nvidia-smi -l 1
```
