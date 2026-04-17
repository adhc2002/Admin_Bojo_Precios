# 🛡️ Panel de Administración - Mi Bojo App

> 🚧 **ESTADO DEL PROYECTO: EN DESARROLLO ACTIVO (FASE BETA)** 🚧

Un dashboard administrativo desarrollado en **Flutter**. Diseñado específicamente para gestionar el ecosistema logístico, el inventario y la experiencia visual de la cooperativa **Agro Servicios Unión de Productores Bojó** en Sanare, Estado Lara.

Este panel permite a los administradores tener un control total sobre la aplicación cliente ("Mi Bojo") en tiempo real, desde la actualización de precios hasta la personalización estética de la interfaz, todo centralizado en un entorno de alto rendimiento (SaaS style).

## ✨ Características Destacadas (Features)

* **💻 Arquitectura 100% Responsiva:** Interfaz adaptable que funciona perfectamente en monitores de escritorio (modo Grid/Sidebar), tablets y dispositivos móviles (modo Drawer/Stack).
* **📊 Dashboard Analítico en Tiempo Real:** Consumo de la API del BCV (DolarAPI) para la tasa oficial del día, junto con métricas en vivo (Streams) de productos activos, incidencias y comentarios.
* **🎨 Motor de Personalización de UI:** "Creador de Temas" interactivo que permite modificar la paleta de colores y el fondo de la app cliente en tiempo real, incluyendo un Mockup interactivo (vista previa en dispositivo virtual).
* **🖼️ Gestor de Cartelera Digital:** Creador de Flyers e imágenes promocionales interactivas con soporte para enlaces externos (WhatsApp, Redes Sociales).
* **☀️ Fondos Dinámicos por Horario:** Configuración de fondos de pantalla automatizados dependiendo de la hora del dispositivo del usuario (Mañana, Tarde, Noche).
* **📦 Control de Inventario Vivo:** Sincronización bidireccional con la base de datos para gestionar existencias, unidades alternas (Bultos, Cajas) y actualizaciones de catálogo.

## 🛠️ Stack Tecnológico

* **Framework Core:** Flutter (Dart) - *Soporte Web, Android e iOS*.
* **Base de Datos / Backend:** Firebase (Cloud Firestore).
* **Arquitectura de UI:** Glassmorphism sutil, transiciones animadas (`AnimatedSwitcher`) y layouts condicionales basados en `MediaQuery`.
* **Paquetes Principales:** * `http` (Consumo de APIs REST).
  * `image_picker` (Gestión de multimedia).
  * `google_fonts` (Tipografía corporativa Poppins & Inter).

## 🔒 Notas sobre Seguridad y Despliegue

> **Aviso de Seguridad:** Los archivos de configuración y credenciales de la base de datos (`google-services.json`, `firebase_options.dart`, etc.) han sido excluidos de este repositorio mediante `.gitignore`. 

Para ejecutar y probar este proyecto en un entorno local:
1. Clona el repositorio: `git clone https://github.com/adhc2002/Bojo_Admin_Panel.git`
2. Conecta tu propio proyecto de Firebase insertando tus llaves en la carpeta `android/app/` y `lib/`.
3. Instala las dependencias:
   ```bash
   flutter pub get
4. Ejecuta el proyecto (Se recomienda Chrome para la experiencia Desktop o un emulador para la vista móvil):
Bash
   flutter run -d chrome
________________________________________________________________________
Desarrollado para la optimización logística y comercial en Sanare, Lara.
