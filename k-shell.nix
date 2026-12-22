{ pkgs, ... }:

pkgs.writeShellScriptBin "k-shell" ''
  # Ensure dependencies are available in the $PATH
  PATH="${pkgs.kubectl}/bin:${pkgs.fzf}/bin:$PATH"

  # Session isolation logic
  SESSION_ID=$(basename "$(tty)")
  export KUBECONFIG="$HOME/.kube/config.session.$SESSION_ID"

  if [ ! -f "$KUBECONFIG" ]; then
      if [ ! -f "$HOME/.kube/config" ]; then
          echo "Error: ~/.kube/config not found"
          exit 1
      fi

      cp "$HOME/.kube/config" "$KUBECONFIG"
      
      echo "--- Select GKE Context ---"
      SELECTED_CONTEXT=$(kubectl config get-contexts -o name | fzf --height 40% --border)
      
      if [ -n "$SELECTED_CONTEXT" ]; then
          kubectl config use-context "$SELECTED_CONTEXT" > /dev/null
      fi
  fi

  # Create temp bashrc to inject prompt without breaking user aliases
  TMP_BASHRC=$(mktemp)
  echo "source ~/.bash_profile" > "$TMP_BASHRC"
  echo "export PS1='\[\e[33m\](k8s-session:$SESSION_ID)\[\e[m\] \[\e[32m\](\$(kubectl config current-context))\[\e[m\] \w \n \$ '" >> "$TMP_BASHRC"
  
  trap "rm -f $KUBECONFIG $TMP_BASHRC" EXIT
  bash --init-file "$TMP_BASHRC"
''
