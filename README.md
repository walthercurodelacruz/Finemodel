# <img src="assets/icons/journal-code.svg" width="26" height="26" align="absmiddle" alt=""> Mi bitácora de afinamiento de llama.cpp en RTX 3060

![Estado](https://img.shields.io/badge/Estado-Notas_en_desarrollo_constante-d97706?style=flat-square)
![GPU](https://img.shields.io/badge/GPU-RTX_3060_12GB-198754?style=flat-square)
![Backend](https://img.shields.io/badge/Backend-llama.cpp_CUDA-0d6efd?style=flat-square)

> [!WARNING]
> <img src="assets/icons/exclamation-triangle-fill.svg" width="16" height="16" align="absmiddle" alt=""> **Modo notas en desarrollo constante:** Este repositorio funciona como una bitácora de pruebas en curso. Los comandos, parámetros, métricas y observaciones aquí documentados pueden cambiar de un momento a otro a medida que se realicen nuevas mediciones y ajustes.

Aquí registro los ajustes con los que busco sacar el máximo provecho de cada modelo en mi RTX 3060 de 12 GB. Cada guía incluye comandos listos para pegar en Windows, los resultados que registré y las decisiones que tomé para equilibrar rendimiento, calidad de las respuestas y estabilidad. Iré agregando scripts y configuraciones reutilizables a medida que avance la bitácora.

## Perfiles por modelo

<img src="assets/icons/speedometer2.svg" width="16" height="16" align="absmiddle" alt=""> Resumen actual de perfiles y mediciones registradas:

| Estado | Modelo | Perfil documentado | Resultado registrado |
| :---: | --- | --- | --- |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Prueba completa" alt="Completa"> | [Qwen3.5-35B-A3B · Q4_K_M](Qwen3.5-35B-A3B-CUDA-F.md) | CUDA F, chat local | 46,31 tokens/s de prompt y 24,63 tokens/s de generación en una prueba completa. |
| <img src="assets/icons/clock-history.svg" width="16" height="16" title="Medición parcial / pendiente de verificar" alt="Parcial"> | [Qwen3.6-35B-A3B · UD-Q4_K_XL](Qwen3.6-35B-A3B-CUDA-F-LAN.md) | CUDA F, proyector de imágenes, MTP desactivado y configuración LAN | 40,96 tokens/s de prompt y 20,74 tokens/s de generación en una medición parcial sin MTP. Acceso LAN pendiente de verificar. |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Qwen3-Coder-30B-A3B-Instruct · Q4_K_M](Qwen3-Coder-30B-A3B-CUDA-F-LAN.md) | Perfiles `64K` (`q4_0`/`q8_0`, `-ub 1024`) y `256K` (`q4_0`, `-ub 512`) con `--fit-target 384` | Hasta 84,90 t/s pp y 18,24 t/s tg en frío (215,36 pp / 20,14 tg en `llama-server` caliente) a 64K `q4_0`; 41,37 t/s pp y 10,59 t/s tg a 256K. |
| <img src="assets/icons/check-circle-fill.svg" width="16" height="16" title="Afinamiento 64K y 256K verificado" alt="Verificado"> | [Inkling-2-Mini · Q4_K_M](Inkling-2-Mini-CUDA.md) | Perfiles `64K` (`q8_0`/`q4_0`) y `256K` (`q4_0`) con bloques en bucle fijados en GPU | Hasta 51,62 t/s de prompt y 16,97 t/s de generación en `llama-server` a 64K (`q8_0`); 27,35 t/s de prompt y 12,62 t/s de generación a 256K (`q4_0`). |

## Antes de pegar un comando

- <img src="assets/icons/gpu-card.svg" width="16" height="16" align="absmiddle" alt=""> Los perfiles parten de **Windows 11, NVIDIA RTX 3060 de 12 GB y `llama.cpp` con CUDA ya operativo**. El equipo de referencia usa un Ryzen 5 5600XT de 6 núcleos y el build `b12621`, commit `e50c254a2`. [Versión de referencia de llama.cpp](https://github.com/ggml-org/llama.cpp/releases/tag/b12621)
- <img src="assets/icons/memory.svg" width="16" height="16" align="absmiddle" alt=""> Las mediciones de Qwen3.5 y Qwen3.6 se hicieron con **32 GB de RAM**. Ambos perfiles también funcionaron con **16 GB de RAM**, llegando al límite de la memoria disponible.
- <img src="assets/icons/terminal.svg" width="16" height="16" align="absmiddle" alt=""> Ejecuta los bloques en **CMD** o en **Visual Studio Developer Command Prompt (x64)**. Pega el bloque completo y deja `^` como último carácter de cada línea continuada. Ajusta `C:\IA\llama.cpp\build-cuda\bin\Release` y las rutas de los GGUF si tus archivos están en otra carpeta. Cada guía indica la cuantización utilizada.
- <img src="assets/icons/sliders.svg" width="16" height="16" align="absmiddle" alt=""> Arranca un perfil a la vez. Todos usan el puerto `8080` y comparten los recursos de la RTX 3060. Si vas a cambiar de perfil, detén el servidor anterior con `Ctrl+C`.

---

<sub>Iconos de interfaz provenientes de [Bootstrap Icons](https://icons.getbootstrap.com/) (MIT) y [Font Awesome Free](https://fontawesome.com/) (CC BY 4.0).</sub>
