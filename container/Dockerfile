ARG PY=python@sha256:e48f59cdba69a3cbd9ed2cf0f348d90d45a8d350d98134cf1070bc106ee9ed90
FROM ${PY} AS build
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates gcc libc6-dev \
 && curl -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain 1.98.1
ENV PATH=/root/.cargo/bin:$PATH
RUN pip install --no-cache-dir maturin==1.16.0
COPY base /src/base
COPY head /src/head
RUN for v in base head; do cd /src/$v && maturin build --release --locked -i python3 -o /wheels-$v \
      && python -m zipfile -e /wheels-$v/*.whl /site-$v || exit 1; done \
 && rustc --version > /rustc-version && maturin --version > /maturin-version

FROM ${PY}
COPY --from=build /site-base /opt/base
COPY --from=build /site-head /opt/head
COPY bench /opt/bench
COPY --from=build /rustc-version /maturin-version /opt/
RUN python -m compileall -q /opt/base /opt/head /opt/bench \
 && sha256sum /opt/base/exprcore/core/_compiled*.so /opt/head/exprcore/core/_compiled*.so > /opt/core-sha256
