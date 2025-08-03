#!/bin/bash
# Enhanced Python Installation Script
# Installs Python from source with virtual environment and common packages
# Usage: ./install_python.sh <python_version> [options]
# Example: ./install_python.sh 3.11.7 --with-jupyter --env-name myproject

set -e

# Default values
PYTHON_VERSION=""
ENV_NAME="python_env"
INSTALL_JUPYTER=false
INSTALL_SCIENTIFIC=false
INSTALL_WEB=false
INSTALL_ML=false
CUSTOM_REQUIREMENTS=""
BUILD_OPTS=""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to show usage
show_usage() {
    cat << EOF
Usage: $0 <python_version> [options]

Arguments:
    python_version    Python version to install (e.g., 3.11.7, 3.10.12)

Options:
    --env-name NAME        Set virtual environment name (default: python_env)
    --with-jupyter         Install Jupyter, ipykernel and related packages
    --with-scientific      Install scientific packages (numpy, pandas, matplotlib, scipy)
    --with-web             Install web development packages (flask, requests, fastapi)
    --with-ml              Install machine learning packages (scikit-learn, tensorflow, pytorch)
    --requirements FILE    Install packages from requirements file
    --build-opts "OPTS"    Additional build options for Python compilation
    --help                 Show this help message

Examples:
    $0 3.11.7
    $0 3.10.12 --with-jupyter --env-name data_science
    $0 3.11.7 --with-scientific --with-ml --requirements requirements.txt
EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --env-name)
            ENV_NAME="$2"
            shift 2
            ;;
        --with-jupyter)
            INSTALL_JUPYTER=true
            shift
            ;;
        --with-scientific)
            INSTALL_SCIENTIFIC=true
            shift
            ;;
        --with-web)
            INSTALL_WEB=true
            shift
            ;;
        --with-ml)
            INSTALL_ML=true
            shift
            ;;
        --requirements)
            CUSTOM_REQUIREMENTS="$2"
            shift 2
            ;;
        --build-opts)
            BUILD_OPTS="$2"
            shift 2
            ;;
        --help)
            show_usage
            exit 0
            ;;
        -*)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
        *)
            if [ -z "$PYTHON_VERSION" ]; then
                PYTHON_VERSION="$1"
            else
                print_error "Multiple Python versions specified"
                show_usage
                exit 1
            fi
            shift
            ;;
    esac
done

# Check if Python version is provided
if [ -z "$PYTHON_VERSION" ]; then
    print_error "Python version is required"
    show_usage
    exit 1
fi

print_status "Starting Python $PYTHON_VERSION installation with environment '$ENV_NAME'"

# Install system dependencies
print_status "Installing system dependencies..."
sudo apt-get update
sudo apt-get install -y \
    build-essential \
    libssl-dev \
    libffi-dev \
    libncurses5-dev \
    libncursesw5-dev \
    libreadline-dev \
    libdb5.3-dev \
    libgdbm-dev \
    libsqlite3-dev \
    libssl-dev \
    libbz2-dev \
    libexpat1-dev \
    liblzma-dev \
    zlib1g-dev \
    libcurl4-openssl-dev \
    libssl-dev \
    wget \
    curl \
    llvm \
    tk-dev \
    python3-dev \
    python3-pip

# Check if pyenv is already installed
if ! command -v pyenv &> /dev/null; then
    print_status "Installing pyenv..."
    curl https://pyenv.run | bash
    
    # Add pyenv to PATH for current session
    export PATH="$HOME/.pyenv/bin:$PATH"
    eval "$(pyenv init --path)"
    eval "$(pyenv init -)"
    eval "$(pyenv virtualenv-init -)"
    
    # Add pyenv to shell configuration files
    for rc_file in ~/.bashrc ~/.zshrc ~/.profile; do
        if [ -f "$rc_file" ]; then
            if ! grep -q "pyenv init" "$rc_file"; then
                print_status "Adding pyenv configuration to $rc_file"
                cat >> "$rc_file" << 'EOL'

# Pyenv configuration
export PATH="$HOME/.pyenv/bin:$PATH"
eval "$(pyenv init --path)"
eval "$(pyenv init -)"
eval "$(pyenv virtualenv-init -)"
EOL
            fi
        fi
    done
else
    print_status "pyenv is already installed"
    export PATH="$HOME/.pyenv/bin:$PATH"
    eval "$(pyenv init --path)"
    eval "$(pyenv init -)"
    eval "$(pyenv virtualenv-init -)"
fi

# Set build options for Python compilation
if [ -n "$BUILD_OPTS" ]; then
    export PYTHON_CONFIGURE_OPTS="$BUILD_OPTS"
    print_status "Using build options: $BUILD_OPTS"
else
    # Default optimized build options
    export PYTHON_CONFIGURE_OPTS="--enable-optimizations --with-lto"
    print_status "Using default optimized build options"
fi

# Install the specified Python version
print_status "Installing Python $PYTHON_VERSION (this may take a while)..."
if pyenv versions | grep -q "$PYTHON_VERSION"; then
    print_warning "Python $PYTHON_VERSION is already installed"
else
    pyenv install "$PYTHON_VERSION"
fi

# Remove existing virtual environment if it exists
if pyenv versions | grep -q "$ENV_NAME"; then
    print_warning "Virtual environment '$ENV_NAME' already exists. Removing..."
    pyenv virtualenv-delete -f "$ENV_NAME"
fi

# Create a virtual environment with the specified Python version
print_status "Creating virtual environment '$ENV_NAME'..."
pyenv virtualenv "$PYTHON_VERSION" "$ENV_NAME"

# Activate the virtual environment
print_status "Activating virtual environment..."
pyenv activate "$ENV_NAME"

# Upgrade pip and install basic tools
print_status "Upgrading pip and installing basic tools..."
pip install --upgrade pip setuptools wheel

# Create requirements directory
REQUIREMENTS_DIR="$(dirname "$0")/requirements"
mkdir -p "$REQUIREMENTS_DIR"

# Install ipykernel by default
print_status "Installing ipykernel..."
pip install ipykernel
python -m ipykernel install --user --name="$ENV_NAME" --display-name="Python ($ENV_NAME)"

# Install Jupyter packages if requested
if [ "$INSTALL_JUPYTER" = true ]; then
    print_status "Installing Jupyter packages..."
    cat > "$REQUIREMENTS_DIR/jupyter.txt" << EOF
jupyter
jupyterlab
notebook
jupyterlab-git
jupyterlab-lsp
python-lsp-server[all]
ipywidgets
voila
nbconvert
EOF
    pip install -r "$REQUIREMENTS_DIR/jupyter.txt"
fi

# Install scientific packages if requested
if [ "$INSTALL_SCIENTIFIC" = true ]; then
    print_status "Installing scientific packages..."
    cat > "$REQUIREMENTS_DIR/scientific.txt" << EOF
numpy
pandas
matplotlib
seaborn
scipy
sympy
plotly
bokeh
altair
statsmodels
EOF
    pip install -r "$REQUIREMENTS_DIR/scientific.txt"
fi

# Install web development packages if requested
if [ "$INSTALL_WEB" = true ]; then
    print_status "Installing web development packages..."
    cat > "$REQUIREMENTS_DIR/web.txt" << EOF
flask
fastapi
uvicorn
requests
httpx
aiohttp
django
tornado
websockets
jinja2
EOF
    pip install -r "$REQUIREMENTS_DIR/web.txt"
fi

# Install machine learning packages if requested
if [ "$INSTALL_ML" = true ]; then
    print_status "Installing machine learning packages..."
    cat > "$REQUIREMENTS_DIR/ml.txt" << EOF
scikit-learn
xgboost
lightgbm
catboost
tensorflow
torch
torchvision
transformers
datasets
accelerate
EOF
    pip install -r "$REQUIREMENTS_DIR/ml.txt"
fi

# Install custom requirements if provided
if [ -n "$CUSTOM_REQUIREMENTS" ] && [ -f "$CUSTOM_REQUIREMENTS" ]; then
    print_status "Installing packages from $CUSTOM_REQUIREMENTS..."
    pip install -r "$CUSTOM_REQUIREMENTS"
fi

# Create a default requirements.txt file
print_status "Creating default requirements.txt file..."
cat > "requirements.txt" << EOF
# Basic Python packages
ipykernel
requests
python-dotenv
pyyaml
click
rich
typer

# Add your project-specific requirements below
EOF

# Set the virtual environment as default
echo "export PYENV_VERSION=$ENV_NAME" >> ~/.bashrc

# Create activation script
cat > "activate_env.sh" << EOF
#!/bin/bash
# Activate the Python virtual environment
export PATH="\$HOME/.pyenv/bin:\$PATH"
eval "\$(pyenv init --path)"
eval "\$(pyenv init -)"
eval "\$(pyenv virtualenv-init -)"
pyenv activate $ENV_NAME
echo "Activated Python $PYTHON_VERSION virtual environment: $ENV_NAME"
EOF
chmod +x activate_env.sh

# Create deactivation script
cat > "deactivate_env.sh" << EOF
#!/bin/bash
# Deactivate the Python virtual environment
pyenv deactivate
echo "Deactivated virtual environment"
EOF
chmod +x deactivate_env.sh

# Print installation summary
print_success "Installation completed successfully!"
echo
echo "======================================"
echo "Installation Summary:"
echo "======================================"
echo "Python Version: $PYTHON_VERSION"
echo "Virtual Environment: $ENV_NAME"
echo "Installation Path: $(pyenv prefix)"
echo "Jupyter Kernel: $([ "$INSTALL_JUPYTER" = true ] && echo "Installed" || echo "Not installed")"
echo "Scientific Packages: $([ "$INSTALL_SCIENTIFIC" = true ] && echo "Installed" || echo "Not installed")"
echo "Web Packages: $([ "$INSTALL_WEB" = true ] && echo "Installed" || echo "Not installed")"
echo "ML Packages: $([ "$INSTALL_ML" = true ] && echo "Installed" || echo "Not installed")"
echo
echo "======================================"
echo "Usage Instructions:"
echo "======================================"
echo "1. Restart your terminal or run: source ~/.bashrc"
echo "2. Activate environment: pyenv activate $ENV_NAME"
echo "   Or use the script: ./activate_env.sh"
echo "3. Deactivate environment: pyenv deactivate"
echo "   Or use the script: ./deactivate_env.sh"
echo
echo "4. To use in Jupyter:"
echo "   - Start Jupyter: jupyter lab"
echo "   - Select kernel: Python ($ENV_NAME)"
echo
echo "5. Install additional packages:"
echo "   - Add to requirements.txt and run: pip install -r requirements.txt"
echo "   - Or install directly: pip install package_name"
echo
echo "Files created:"
echo "- requirements.txt (default packages)"
echo "- activate_env.sh (activation script)"
echo "- deactivate_env.sh (deactivation script)"
echo "- requirements/ (package requirement files)"
echo
print_success "Ready to use Python $PYTHON_VERSION!"