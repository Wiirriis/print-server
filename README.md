# PrintServer

![Windows](https://img.shields.io/badge/Platform-Windows-blue)
![Python](https://img.shields.io/badge/Python-3.10%2B-green)
![License](https://img.shields.io/badge/License-MIT-yellow)

Sistema de impresión remota para Windows con interfaz web responsive, gestión de colas y acceso remoto opcional mediante Cloudflare Tunnel.

## ✨ Características

- 🖨️ **Impresión automática** en tamaño carta (8.5 x 11 pulgadas)
- 🎨 **Escala de grises y duplex** configurables
- 📱 **Interfaz web responsive** - acceso desde PC y móvil
- ⏱️ **Monitoreo en tiempo real** del estado de impresión
- 🔄 **Cola de trabajos** con estados (pendiente, imprimiendo, completado)
- 🌐 **Acceso remoto opcional** mediante Cloudflare Tunnel (100% gratis)
- 🚀 **Inicio automático** con Windows
- ⚙️ **Fácil configuración** mediante archivo config.ini

## 📋 Requisitos del Sistema

- Windows 10/11 (64-bit)
- [Ghostscript 10.06.0](https://ghostscript.com/releases/gsdnld.html) o superior
- Impresora instalada y configurada en Windows
- 100 MB de espacio en disco

## 🚀 Instalación

### Opción A: Descarga release pre-compilado (Recomendado)

1. Descarga la última versión desde [Releases](../../releases)
2. Descomprime el archivo ZIP
3. Instala Ghostscript si no lo tienes: [Descargar aquí](https://ghostscript.com/releases/gsdnld.html)
4. Haz clic derecho en `install.ps1` y selecciona **"Run with PowerShell"**
5. Sigue las instrucciones en pantalla
6. Edita `C:\Program Files\PrintServer\config.ini` y configura el nombre de tu impresora
7. Reinicia PrintServer o reinicia el equipo

### Opción B: Compilar desde fuente

```powershell
# Clonar el repositorio
git clone https://github.com/tu-usuario/printserver.git
cd printserver

# Instalar dependencias
pip install -r requirements.txt
pip install pyinstaller

# Compilar
pyinstaller PrintServer.spec

# El ejecutable estará en dist/PrintServer.exe
```

## 🔧 Configuración

Edita el archivo `config.ini` (ubicado en `C:\Program Files\PrintServer\config.ini` después de instalar):

```ini
[Printer]
name = Canon GX3000 Series    # Cambia por el nombre de tu impresora
pdf_folder = C:\manuales       # Carpeta donde estarán los PDFs

[Server]
host = 0.0.0.0
port = 5000

[Ghostscript]
path = C:\Program Files\gs\gs10.06.0\bin\gswin64c.exe
```

### ¿Cómo encontrar el nombre de mi impresora?

1. Abre **Panel de Control** > **Dispositivos e impresoras**
2. Copia el nombre exacto de tu impresora (con mayúsculas y espacios)
3. Pégalo en `config.ini` en la línea `name =`

## 📖 Uso

### Acceso Local

Abre tu navegador y ve a:
- **Desde el servidor:** `http://localhost:5000`
- **Desde otra PC en la red:** `http://<IP-del-servidor>:5000`

### Agregar PDFs

1. Copia tus archivos PDF a `C:\manuales\`
2. Se mostrarán automáticamente en la interfaz web

### Imprimir

1. Selecciona el PDF de la lista
2. Elige el número de copias
3. Activa/desactiva **Escala de grises** y **Duplex** según necesites
4. Haz clic en **Imprimir**
5. El estado se actualizará automáticamente en la interfaz

## 🌐 Acceso Remoto (Opcional)

PrintServer puede ser accesible desde internet de forma segura y **100% gratuita** usando Cloudflare Tunnel, sin necesidad de abrir puertos en tu router.

### Requisitos

- Cuenta de Cloudflare (gratis) - [Registrarse aquí](https://dash.cloudflare.com/sign-up)
- 5 minutos de configuración

### Instalación del Túnel

1. **Descarga cloudflared:**
   - Ve a [GitHub Releases de Cloudflare](https://github.com/cloudflare/cloudflared/releases/latest)
   - Descarga `cloudflared-windows-amd64.exe`
   - Renómbralo a `cloudflared.exe`
   - Colócalo en: `C:\Program Files\PrintServer\.cloudflared\`

2. **Ejecuta el script de configuración:**
   ```powershell
   # Haz clic derecho > Run with PowerShell
   C:\Program Files\PrintServer\scripts\setup-tunnel.ps1
   ```

3. **Sigue las instrucciones:**
   - Se abrirá tu navegador para autenticarte en Cloudflare
   - Ingresa un nombre para tu túnel (ej: `printserver`)
   - El script te mostrará tu URL pública

4. **¡Listo!** Tu PrintServer ahora es accesible desde:
   ```
   https://tu-tunnel-xyz.trycloudflare.com
   ```

### Características del Túnel

✅ **URL permanente** - No cambia al reiniciar
✅ **HTTPS gratuito** - Certificado SSL automático
✅ **Sin abrir puertos** - Todo por túnel seguro
✅ **Inicio automático** - Se inicia con Windows
✅ **Sin límite de ancho de banda** - Plan gratuito ilimitado

### Encontrar tu URL del túnel

Si olvidaste tu URL:

1. Ve a [Cloudflare Zero Trust Dashboard](https://one.dash.cloudflare.com/)
2. Navega a **Networks** > **Tunnels**
3. Encuentra tu túnel y copia la URL pública

### Desinstalar el túnel

```powershell
# Detener y desinstalar servicio
cloudflared service uninstall
```

## 🛠️ Solución de Problemas

### PrintServer no inicia

- ✅ Verifica que Ghostscript esté instalado correctamente
- ✅ Asegúrate que el puerto 5000 no esté en uso
- ✅ Revisa los logs en: `C:\ProgramData\PrintServer\logs\`

### No imprime

- ✅ Verifica el nombre de la impresora en `config.ini`
- ✅ Asegúrate que la impresora esté encendida y conectada
- ✅ Revisa la cola de impresión de Windows

### Imprime en A4 en lugar de Carta

- ✅ Abre las preferencias de tu impresora
- ✅ Configura "Letter" como tamaño de papel predeterminado

### El túnel no funciona después de reiniciar

- ✅ Abre **Services** (services.msc)
- ✅ Busca el servicio "cloudflared"
- ✅ Si está detenido, inícialo manualmente

## 🗂️ Estructura del Proyecto

```
printserver/
├── src/
│   └── server.py              # Código fuente principal
├── scripts/
│   ├── install.ps1            # Instalador
│   ├── uninstall.ps1          # Desinstalador
│   └── setup-tunnel.ps1       # Configurador de túnel (opcional)
├── .gitignore
├── requirements.txt           # Dependencias Python
├── config.ini.example         # Template de configuración
├── PrintServer.spec           # Configuración PyInstaller
├── README.md
└── LICENSE
```

## 🔨 Desarrollo

### Ejecutar en modo desarrollo

```powershell
# Instalar dependencias
pip install -r requirements.txt

# Ejecutar
python src/server.py
```

El servidor estará disponible en `http://localhost:5000`

### Compilar nuevo ejecutable

```powershell
pyinstaller PrintServer.spec
```

El ejecutable se generará en `dist/PrintServer.exe`

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Por favor:

1. Haz fork del repositorio
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver el archivo [LICENSE](LICENSE) para más detalles.

## 🙏 Agradecimientos

- [Flask](https://flask.palletsprojects.com/) - Framework web
- [Ghostscript](https://www.ghostscript.com/) - Motor de impresión PDF
- [Cloudflare](https://www.cloudflare.com/) - Túnel seguro gratuito
- [PyInstaller](https://www.pyinstaller.org/) - Empaquetado de aplicaciones Python

---

**PrintServer v1.0** - Sistema de Impresión Remota para Windows
