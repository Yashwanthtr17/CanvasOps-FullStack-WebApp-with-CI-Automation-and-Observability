pipeline {
    agent any

    // Jenkins runs this pipeline when:
    // 1. Someone clicks "Build Now".
    // 2. pollSCM finds a new commit on master (checked about every 5 minutes).
    triggers {
        pollSCM('H/5 * * * *')
    }

    options {
        timeout(time: 25, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    // The six stages below call scripts/ci.sh so local CI and Jenkins share
    // one implementation. The script uses an isolated project, ports,
    // volume, and temporary credentials.
    stages {
        stage('Check Docker') {
            steps {
                sh 'bash scripts/ci.sh check'
            }
        }

        stage('Prepare Test Environment') {
            steps {
                sh 'bash scripts/ci.sh prepare'
            }
        }

        stage('Build App Image') {
            steps {
                sh 'bash scripts/ci.sh build'
            }
        }

        stage('Check PHP Syntax') {
            steps {
                sh 'bash scripts/ci.sh lint'
            }
        }

        stage('Start Test Stack') {
            steps {
                sh 'bash scripts/ci.sh start'
            }
        }

        stage('Run 18 Smoke Tests') {
            steps {
                sh 'bash scripts/ci.sh test'
            }
        }
    }

    post {
        always {
            // Archive logs even when an earlier stage failed.
            sh 'bash scripts/ci.sh cleanup || echo "WARNING: cleanup reported an error."'
            archiveArtifacts artifacts: 'compose-logs.txt', allowEmptyArchive: true
        }
        success {
            echo 'CI passed: image built, PHP syntax checked, stack started, and all 18 smoke tests passed.'
        }
        failure {
            echo 'CI failed. Open compose-logs.txt in the build artifacts to see what happened.'
        }
    }
}
