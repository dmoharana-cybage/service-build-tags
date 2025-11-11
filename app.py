from flask import Flask, jsonify, render_template, request
import subprocess
import os
import logging

app = Flask(__name__)

# Configure logging
logging.basicConfig(level=logging.DEBUG)
logger = logging.getLogger(__name__)

SCRIPT_PATH = os.path.join(os.path.dirname(__file__), 'get-build-tags.sh')

# Available clusters
AVAILABLE_CLUSTERS = [
    'qa-sc-us-k8s-admin',
    'qa-eus-k8s-admin'
]

def get_cluster_name():
    """Get current kubectl cluster name"""
    try:
        # Get current context name which often contains the cluster name
        result = subprocess.run(['kubectl', 'config', 'current-context'], capture_output=True, text=True, check=True)
        cluster_name = result.stdout.strip()
        return cluster_name
    except Exception as e:
        logger.error(f"Failed to get cluster name: {e}")
        return 'unknown'

def get_k8s_data():
    try:
        logger.info(f"Executing script: {SCRIPT_PATH}")
        
        # Check if script exists
        if not os.path.exists(SCRIPT_PATH):
            logger.error(f"Script not found: {SCRIPT_PATH}")
            return {'error': f'Script not found: {SCRIPT_PATH}'}
        
        # Make script executable
        os.chmod(SCRIPT_PATH, 0o755)
        
        result = subprocess.run([SCRIPT_PATH], capture_output=True, text=True, check=True)
        logger.info(f"Script output: {result.stdout}")
        
        if result.stderr:
            logger.warning(f"Script stderr: {result.stderr}")
        
        lines = result.stdout.strip().split('\n')
        data = []
        for line in lines:
            if not line or line.startswith('Debug:') or line.startswith('Fetching'):
                continue  # Skip debug lines and status messages
            
            # Skip header and separator lines
            if 'SERVICE' in line and 'TAG' in line and 'STATUS' in line and 'AGE' in line:
                continue
            if line.strip().replace('-', '').strip() == '':
                continue
            if set(line.strip()) <= set('- '):
                continue
                
            # Parse fixed-width columns based on the shell script output format
            # SERVICE (0-40), TAG (41-91), STATUS (92-104), AGE (105+)
            if len(line) >= 105:  # Ensure line is long enough to have all columns
                service = line[0:40].strip()
                tag = line[41:91].strip() 
                status = line[92:104].strip()
                age = line[105:].strip()
                
                if service and tag and status and age:  # Ensure all fields have content
                    data.append({
                        'service': service,
                        'tag': tag,
                        'status': status,
                        'age': age
                    })
        
        logger.info(f"Parsed {len(data)} services")
        return data
    except subprocess.CalledProcessError as e:
        logger.error(f"Script execution failed: {e}")
        logger.error(f"Return code: {e.returncode}")
        logger.error(f"Stdout: {e.stdout}")
        logger.error(f"Stderr: {e.stderr}")
        return {'error': f'Script execution failed: {e.stderr or e.stdout}'}
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        return {'error': str(e)}

@app.route('/api/services')
def services():
    logger.info("API endpoint /api/services called")
    data = get_k8s_data()
    cluster_name = get_cluster_name()
    
    response = {
        'cluster': cluster_name,
        'services': data
    }
    logger.info(f"Returning data for cluster: {cluster_name}")
    return jsonify(response)


@app.route('/api/clusters')
def clusters():
    """Get list of available clusters"""
    logger.info("API endpoint /api/clusters called")
    current_cluster = get_cluster_name()
    return jsonify({
        'available': AVAILABLE_CLUSTERS,
        'current': current_cluster
    })


@app.route('/api/switch-cluster', methods=['POST'])
def switch_cluster():
    """Switch to a different cluster using kubectx"""
    try:
        data = request.get_json()
        cluster_name = data.get('cluster')
        
        if not cluster_name:
            return jsonify({'error': 'Cluster name is required'}), 400
        
        if cluster_name not in AVAILABLE_CLUSTERS:
            return jsonify({'error': f'Invalid cluster name. Must be one of: {", ".join(AVAILABLE_CLUSTERS)}'}), 400
        
        logger.info(f"Switching to cluster: {cluster_name}")
        
        # Use kubectx to switch cluster
        result = subprocess.run(['kubectx', cluster_name], capture_output=True, text=True, check=True)
        logger.info(f"kubectx output: {result.stdout}")
        
        # Verify the switch
        current_cluster = get_cluster_name()
        
        return jsonify({
            'success': True,
            'cluster': current_cluster,
            'message': f'Switched to cluster: {current_cluster}'
        })
    except subprocess.CalledProcessError as e:
        logger.error(f"Failed to switch cluster: {e}")
        logger.error(f"Stderr: {e.stderr}")
        return jsonify({'error': f'Failed to switch cluster: {e.stderr}'}), 500
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        return jsonify({'error': str(e)}), 500


@app.route('/')
def index():
    logger.info("Index page requested")
    return render_template('index.html')

if __name__ == '__main__':
    logger.info("Starting Flask application...")
    app.run(host='0.0.0.0', port=5000, debug=True)
