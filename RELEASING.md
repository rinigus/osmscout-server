# Releasing new version

Update translations using Podman and the local Transifex client:

```
scripts/update-translations
```

Commit all translations

```
git add translations/*ts
git status
git commit -m "update translations"
```

Bump version and write changelog

```
emacs rpm/harbour-osmscout-server.spec rpm/harbour-osmscout-server.changes
emacs CMakeLists.txt packaging/osmscout-server.appdata.xml packaging/click/manifest.json
```

Commit version changes
```
git add CMakeLists.txt packaging/osmscout-server.appdata.xml rpm/harbour-osmscout-server.changes rpm/harbour-osmscout-server.spec packaging/click/manifest.json
git status
git commit -m "bump version"
```

Make a release at Github. Vendored release is added by CI.
