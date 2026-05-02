# docker-desktop-linux
A wrapper for docker commands on linux.

Running docker containers on linux gives less control over resource allocation, something handled on Windows and OS X with Docker Desktop.

This wrapper offers a way to configure resources globally with options to override for a given project or by service.


## Configuration

Simply create a configuration file with limits for CPU and memory, add overrides per service by service name.

#### Example

docker-desktop-resources.yml

```
cpu_limit: "1.5"
mem_limit: "2G"

services:
  db:
    cpu_limit: "4.0"
    mem_limit: "8G"
```

### Configuration Scope

~/.config/docker-desktop/resources.yml - global configuration
{project-directory}/docker-desktop-resources.yml - per project override
