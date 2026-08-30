#!/bin/bash

xhost +
docker run --rm -it -m 16g --gpus all --privileged --network host --name humble_cuda --group-add video --env DISPLAY --volume /tmp/.X11-unix:/tmp/.X11-unix:rw --volume /dev:/dev:rw --volume ${PWD}:/root/WORKDIR:rw sarubito2020/humble_cuda:latest
