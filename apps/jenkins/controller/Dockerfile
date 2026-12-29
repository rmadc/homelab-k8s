# The Jenkins controller's image: Jenkins with its plugins already inside, so
# that a start downloads nothing and every start runs the same versions.
# Built by .github/workflows/jenkins-controller.yml; ../values.yaml pins it.
FROM jenkins/jenkins:2.580.2-lts-jdk21

# The home root's certificate, which is public, so that Jenkins trusts Keycloak.
# "changeit" is Java's own well-known password for its list of roots.
USER root
COPY cacerts.pem /tmp/ra-home-root.pem
RUN keytool -importcert -noprompt -cacerts -storepass changeit \
    -alias ra-home-root -file /tmp/ra-home-root.pem && rm /tmp/ra-home-root.pem
USER jenkins

COPY plugins.txt /usr/share/jenkins/plugins.txt
# Exactly the listed versions: a dependency missing from the list, or listed too
# old, fails the build instead of being picked for us.
RUN jenkins-plugin-cli --latest false --plugin-file /usr/share/jenkins/plugins.txt
