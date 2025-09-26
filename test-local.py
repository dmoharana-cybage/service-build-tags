#!/usr/bin/env python3
"""
Test script to verify the k8s dashboard works locally
"""
import subprocess
import os
import sys

def test_script():
    """Test the get-build-tags.sh script"""
    script_path = os.path.join(os.path.dirname(__file__), 'get-build-tags.sh')
    
    print("Testing get-build-tags.sh script...")
    try:
        # Make script executable
        os.chmod(script_path, 0o755)
        
        # Run script
        result = subprocess.run([script_path], capture_output=True, text=True, check=True)
        
        lines = result.stdout.strip().split('\n')
        data = []
        for line in lines:
            if not line or line.startswith('Debug:') or line.startswith('Fetching'):
                continue
            parts = line.split()
            if len(parts) >= 4 and parts[0] not in ['SERVICE', '-------', 'Fetching']:
                data.append({
                    'service': parts[0],
                    'tag': parts[1], 
                    'status': parts[2],
                    'age': parts[3]
                })
        
        print(f"✅ Script executed successfully!")
        print(f"✅ Found {len(data)} services")
        
        if data:
            print("\nFirst 5 services:")
            for i, service in enumerate(data[:5]):
                print(f"  {i+1}. {service['service']} ({service['tag']}) - {service['status']} - {service['age']}")
        
        return True
        
    except subprocess.CalledProcessError as e:
        print(f"❌ Script execution failed: {e}")
        print(f"❌ Stderr: {e.stderr}")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def test_flask_app():
    """Test that Flask app can be imported and data function works"""
    print("\nTesting Flask app...")
    try:
        # Import the app
        from app import get_k8s_data
        
        # Test the function
        data = get_k8s_data()
        
        if isinstance(data, dict) and 'error' in data:
            print(f"❌ App returned error: {data['error']}")
            return False
        elif isinstance(data, list):
            print(f"✅ App returned {len(data)} services")
            if data:
                print("First service:", data[0])
            return True
        else:
            print(f"❌ App returned unexpected data type: {type(data)}")
            return False
            
    except Exception as e:
        print(f"❌ Flask app test failed: {e}")
        return False

if __name__ == "__main__":
    print("🧪 Testing k8s-dashboard components\n")
    
    script_ok = test_script()
    app_ok = test_flask_app()
    
    print(f"\n📊 Test Results:")
    print(f"   Script: {'✅ PASS' if script_ok else '❌ FAIL'}")
    print(f"   Flask App: {'✅ PASS' if app_ok else '❌ FAIL'}")
    
    if script_ok and app_ok:
        print("\n🎉 All tests passed! Your dashboard should work correctly.")
        print("\n📝 Next steps:")
        print("   1. Restart your Docker container from Docker Desktop")
        print("   2. Visit http://localhost:5000 in your browser")
        print("   3. You should see your Kubernetes services listed!")
    else:
        print("\n❌ Some tests failed. Check the error messages above.")
        sys.exit(1)