# Podman
podman ps | conteneurs en cours | conteneurs liste
podman ps -a | tous les conteneurs, arrêtés compris | conteneurs tous
podman images | images disponibles | images liste
podman run -it --rm <image> bash | lancer un conteneur jetable | lancer conteneur essai
podman exec -it <conteneur> bash | entrer dans un conteneur | entrer shell
podman logs -f <conteneur> | suivre les journaux | logs
podman stop <conteneur> | arrêter | arrêter stop
podman rm <conteneur> | supprimer un conteneur | supprimer
podman rmi <image> | supprimer une image | supprimer image
podman system prune | nettoyer ce qui n'est plus utilisé ⚠ efface | nettoyer espace
pc up -d | démarrer un docker-compose | compose démarrer
pc down | arrêter un compose | compose arrêter
pc logs -f | journaux d'un compose | compose logs
