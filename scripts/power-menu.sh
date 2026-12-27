
#!/bin/bash

opcao=$(printf "  Desligar\n  Reiniciar\n  Suspender\n  Encerrar sessão\n  Cancelar" | rofi -dmenu -i -p "Energia")

case "$opcao" in
    *Desligar)
        systemctl poweroff
        ;;
    *Reiniciar)
        systemctl reboot
        ;;
    *Suspender)
        systemctl suspend
        ;;
    *"Encerrar sessão")
        i3-msg exit
        ;;
    *Cancelar|"")
        exit 0
        ;;
esac

