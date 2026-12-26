# The Jenkins controller's image: Jenkins with its plugins already inside, so
# that a start downloads nothing and every start runs the same versions.
# Built by .github/workflows/jenkins-controller.yml; base/statefulset.yaml pins it.
FROM jenkins/jenkins:2.580.2-lts-jdk21

COPY plugins.txt /usr/share/jenkins/plugins.txt
# Exactly the listed versions: a dependency missing from the list, or listed too
# old, fails the build instead of being picked for us.
RUN jenkins-plugin-cli --latest false --plugin-file /usr/share/jenkins/plugins.txt
