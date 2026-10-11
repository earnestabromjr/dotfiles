#!/usr/bin/env bash


sudo nmcli connection modify br0 connection.autoconnect no
sudo nmcli connection modify br0-enp5s0 connection.autoconnect no
sudo nmcli connection down br0
sudo nmcli connection modify "Wired connection 1" connection.autoconnect yes
sudo nmcli connection up "Wired connection 1"
