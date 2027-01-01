// Checks for pull requests and for main. Nothing here deploys.
pipeline {
  agent { label 'practice' }

  stages {
    stage('Checks') {
      // Independent of each other, so one failure does not hide the others.
      parallel {
        // plain: Makes sure the settings files are written correctly.
        stage('YAML') {
          steps { sh 'sh ci/yaml.sh' }
        }
        // plain: Puts together the instructions for the cluster, to see that nothing is missing.
        stage('Manifests render') {
          steps { sh 'sh ci/manifests.sh' }
        }
        // plain: Checks the settings of the tool that keeps an eye on the cluster.
        stage('Prometheus config') {
          steps { sh 'sh ci/prometheus.sh' }
        }
        // plain: Checks that every dashboard file can be loaded and gets deployed.
        stage('Dashboards') {
          steps { sh 'sh ci/dashboards.sh' }
        }
      }
    }
  }
}
