# syntax=docker/dockerfile:1.7

ARG DOTNET_VERSION=10.0
ARG NODE_MAJOR=25

# =============================================================================
# Build base
# Містить лише інструменти, необхідні для збірки застосунку.
# Використовується як build, так і dev stage.
# =============================================================================

FROM mcr.microsoft.com/dotnet/sdk:${DOTNET_VERSION} AS build-base

WORKDIR /workspace

ARG NODE_MAJOR

ENV DEBIAN_FRONTEND=noninteractive \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1 \
    DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
    NUGET_XMLDOC_MODE=skip

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
    && mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
        | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_MAJOR}.x nodistro main" \
        > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && npm install --global corepack \
    && corepack enable \
    && corepack install --global yarn@stable


# =============================================================================
# Development container
# Цей stage будується лише тоді, коли target=dev.
# Production build його не використовує.
# =============================================================================

FROM build-base AS dev

WORKDIR /workspace

RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt/lists,sharing=locked \
    set -eux; \
    . /etc/os-release; \
    distro="${ID}"; \
    codename="${VERSION_CODENAME}"; \
    install -m 0755 -d /etc/apt/keyrings; \
    curl -fsSL "https://download.docker.com/linux/${distro}/gpg" \
        -o /etc/apt/keyrings/docker.asc; \
    chmod a+r /etc/apt/keyrings/docker.asc; \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/${distro} ${codename} stable" \
        > /etc/apt/sources.list.d/docker.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        make \
        openssh-client \
        docker-buildx-plugin \
        docker-ce-cli \
        docker-compose-plugin


# =============================================================================
# Service runtime
# Окремий ASP.NET Core runtime-образ для ZyunSoft.VoliaRP.FiveM.Service.
# =============================================================================

FROM build-base AS service-restore

COPY Directory.Build.props Directory.Packages.props NuGet.config ./
COPY src/ZyunSoft.VoliaRP.FiveM.Service/ZyunSoft.VoliaRP.FiveM.Service.csproj src/ZyunSoft.VoliaRP.FiveM.Service/
COPY src/ZyunSoft.VoliaRP.FiveM.Service.Client/ZyunSoft.VoliaRP.FiveM.Service.Client.csproj src/ZyunSoft.VoliaRP.FiveM.Service.Client/
COPY src/ZyunSoft.VoliaRP.FiveM.SharedKernel/ZyunSoft.VoliaRP.FiveM.SharedKernel.csproj src/ZyunSoft.VoliaRP.FiveM.SharedKernel/

RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet restore src/ZyunSoft.VoliaRP.FiveM.Service/ZyunSoft.VoliaRP.FiveM.Service.csproj

FROM service-restore AS service-publish

COPY .yarnrc.yml package.json yarn.lock frontend.targets.ts vite.config.ts tsconfig.json tsconfig.ui.service.json ./

RUN --mount=type=cache,target=/usr/local/share/.cache/yarn,sharing=locked \
    yarn install --immutable

COPY src/ZyunSoft.VoliaRP.FiveM.Service/ src/ZyunSoft.VoliaRP.FiveM.Service/
COPY src/ZyunSoft.VoliaRP.FiveM.Service.Client/ src/ZyunSoft.VoliaRP.FiveM.Service.Client/
COPY src/ZyunSoft.VoliaRP.FiveM.SharedKernel/ src/ZyunSoft.VoliaRP.FiveM.SharedKernel/

RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet publish src/ZyunSoft.VoliaRP.FiveM.Service/ZyunSoft.VoliaRP.FiveM.Service.csproj \
    --configuration Release \
    --no-restore \
    --output /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:${DOTNET_VERSION} AS runtime

WORKDIR /app

ENV ASPNETCORE_URLS=http://+:8080 \
    DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false

COPY --from=service-publish /app/publish ./

EXPOSE 8080

ENTRYPOINT ["dotnet", "ZyunSoft.VoliaRP.FiveM.Service.dll"]


# =============================================================================
# Migrator runtime
# Консольний образ для застосування FluentMigrator-міграцій PostgreSQL.
# Запускається через сервіс migrator у docker-compose.yml.
# =============================================================================

FROM build-base AS migrator-restore

COPY Directory.Build.props Directory.Packages.props NuGet.config ./
COPY src/ZyunSoft.VoliaRP.FiveM.Migrator/ZyunSoft.VoliaRP.FiveM.Migrator.csproj src/ZyunSoft.VoliaRP.FiveM.Migrator/
COPY src/ZyunSoft.VoliaRP.FiveM.SharedKernel/ZyunSoft.VoliaRP.FiveM.SharedKernel.csproj src/ZyunSoft.VoliaRP.FiveM.SharedKernel/

RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet restore src/ZyunSoft.VoliaRP.FiveM.Migrator/ZyunSoft.VoliaRP.FiveM.Migrator.csproj

FROM migrator-restore AS migrator-publish

COPY src/ZyunSoft.VoliaRP.FiveM.Migrator/ src/ZyunSoft.VoliaRP.FiveM.Migrator/
COPY src/ZyunSoft.VoliaRP.FiveM.SharedKernel/ src/ZyunSoft.VoliaRP.FiveM.SharedKernel/

RUN --mount=type=cache,target=/root/.nuget/packages,sharing=locked \
    dotnet publish src/ZyunSoft.VoliaRP.FiveM.Migrator/ZyunSoft.VoliaRP.FiveM.Migrator.csproj \
    --configuration Release \
    --no-restore \
    --output /app/publish

FROM mcr.microsoft.com/dotnet/runtime:${DOTNET_VERSION} AS migrator

WORKDIR /app

ENV DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false

COPY --from=migrator-publish /app/publish ./

ENTRYPOINT ["dotnet", "ZyunSoft.VoliaRP.FiveM.Migrator.dll"]
