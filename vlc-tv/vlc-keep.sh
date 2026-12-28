#!/bin/bash

# This is script is use to switch between stereo and mono
# to reduce the bluetooth speaker stuttering

while true
do
./vlc-stereo.sh
sleep 15
./vlc-mono.sh
sleep 15
done

