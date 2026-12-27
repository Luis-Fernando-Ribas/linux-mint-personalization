
#!/bin/bash

ip route show default | awk '
NR == 1 {
    for (i = 1; i <= NF; i++) {
        if ($i == "dev") {
            print $(i + 1)
            exit
        }
    }
}'
