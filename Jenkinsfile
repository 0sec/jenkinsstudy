pipeline {
    agent none
    stages {
        stage('Compatibility Matrix') {
            matrix {
                axes {
                    axis {
                        name 'JDK_VERSION';
                        values '17', '21'
                    }
                    axis {
                        name 'DATABASE';
                        values 'mysql', 'postgresql'
                    }
                }
                stages {
                    stage('Test Cell') {
                        agent any
                        steps {
                            echo "JDK=${JDK_VERSION}, DATABASE=${DATABASE}"
                        }
                    }
                }
            }
        }
    }
}
