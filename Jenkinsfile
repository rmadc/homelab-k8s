// Checks for pull requests and for main. Nothing here deploys.
pipeline {
  agent { label 'practice' }

  stages {
    stage('YAML') {
      steps { sh 'sh ci/yaml.sh' }
    }
    stage('Manifests render') {
      steps { sh 'sh ci/manifests.sh' }
    }
    stage('Prometheus config') {
      steps { sh 'sh ci/prometheus.sh' }
    }
  }
}
