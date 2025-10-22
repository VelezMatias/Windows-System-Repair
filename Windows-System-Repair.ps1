# ===============================
# Windows 11 - Script de Reparación y Mantenimiento 
# ===============================
# Ejecutar como Administrador
# Repara imagen, archivos de sistema, firewall y limpieza de componentes
# ================================================================

$fecha = Get-Date -Format "yyyyMMdd_HHmmss"
$logDir = "C:\Informe_de_Seguridad"
if (!(Test-Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
}
$log = "$logDir\Reparacion_$fecha.txt"

Function Log($texto) {
    $linea = "[{0}] {1}" -f (Get-Date -Format "HH:mm:ss"), $texto
    Write-Host $linea
    $linea | Out-File -FilePath $log -Append -Encoding utf8
}

# ==== Inicio ====
Log "=== INICIO DE REPARACIÓN DE SISTEMA ($fecha) ==="

# 1. Verificar y reparar imagen del sistema (DISM)
Log "Verificando integridad de imagen..."
try {
    $dismCheck = (DISM /Online /Cleanup-Image /CheckHealth) | Out-String
    if ($dismCheck -match "repairable") {
        Log "Imagen del sistema dañada. Ejecutando /RestoreHealth..."
        DISM /Online /Cleanup-Image /RestoreHealth | Out-File -FilePath $log -Append -Encoding utf8
        Log "Reparación de imagen completada."
    }
    elseif ($dismCheck -match "healthy") {
        Log "Imagen del sistema sana. No se requiere acción."
    }
    else {
        Log "Resultado de DISM desconocido. Verifique manualmente."
    }
}
catch {
    Log "Error al ejecutar DISM: $_"
}

# 2. Comprobación de archivos del sistema (SFC)
Log "Ejecutando SFC /scannow..."
try {
    sfc /scannow | Out-File -FilePath $log -Append -Encoding utf8
}
catch {
    Log "Error durante SFC: $_"
}

# 3. Verificar y activar perfiles del firewall
Log "Verificando perfiles del firewall..."
try {
    $fwProfiles = Get-NetFirewallProfile
    foreach ($fw in $fwProfiles) {
        if ($fw.Enabled -eq $false) {
            Log "Perfil $($fw.Name) desactivado. Activando..."
            Set-NetFirewallProfile -Profile $fw.Name -Enabled True
            Log "Perfil $($fw.Name) activado."
        }
        else {
            Log "Perfil $($fw.Name) ya activo."
        }
    }
}
catch {
    Log "Error al revisar el firewall: $_"
}

# 4. Limpieza de caché de actualizaciones (Windows Update)
Log "Limpiando caché de Windows Update..."
try {
    net stop wuauserv | Out-Null
    net stop bits | Out-Null
    Remove-Item -Path "C:\Windows\SoftwareDistribution" -Recurse -Force -ErrorAction SilentlyContinue
    net start wuauserv | Out-Null
    net start bits | Out-Null
    Log "Caché de actualizaciones limpiada."
}
catch {
    Log "Error durante la limpieza de actualizaciones: $_"
}

# 5. Limpieza de componentes del sistema (WinSxS)
Log "Ejecutando limpieza de componentes obsoletos..."
try {
    DISM /Online /Cleanup-Image /StartComponentCleanup | Out-File -FilePath $log -Append -Encoding utf8
    Log "Limpieza de componentes completada."
}
catch {
    Log "Error durante la limpieza de componentes: $_"
}

# 6. Restaurar políticas de red
Log "Restaurando políticas de red..."
try {
    netsh winsock reset | Out-Null
    netsh int ip reset | Out-Null
    Log "Configuración de red restaurada."
}
catch {
    Log "Error al restaurar configuración de red: $_"
}

# 7. Limpieza de archivos temporales
Log "Eliminando archivos temporales..."
try {
    Get-ChildItem "$env:TEMP" -Recurse -ErrorAction SilentlyContinue |
    Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
    Log "Archivos temporales eliminados."
}
catch {
    Log "Error al eliminar archivos temporales: $_"
}

# 8. Resumen final
Log "------------------------------------------"
Log "REPARACIÓN FINALIZADA. REINICIE EL EQUIPO."
Log "------------------------------------------"

try {
    Start-Process notepad.exe $log
}
catch {
    Log "No se pudo abrir el log automáticamente: $_"
}
