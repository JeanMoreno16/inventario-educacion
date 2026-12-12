// Crea y muestra un toast de Bootstrap.
// color: primary, success, danger, warning, info...
function mostrarToast(titulo, texto, color, icono) {
  var zona = document.getElementById('zona-toasts');

  var toast = document.createElement('div');
  toast.className = 'toast';
  toast.setAttribute('role', 'alert');
  toast.setAttribute('aria-live', 'polite');
  toast.setAttribute('aria-atomic', 'true');

  var cabecera = document.createElement('div');
  cabecera.className = 'toast-header text-white bg-' + color;
  cabecera.innerHTML =
    '<i class="bi ' + icono + ' me-2"></i>' +
    '<strong class="me-auto"></strong>' +
    '<button type="button" class="btn-close btn-close-white" data-bs-dismiss="toast" aria-label="Cerrar"></button>';
  cabecera.querySelector('strong').textContent = titulo;

  var cuerpo = document.createElement('div');
  cuerpo.className = 'toast-body';
  cuerpo.textContent = texto;

  toast.appendChild(cabecera);
  toast.appendChild(cuerpo);
  zona.appendChild(toast);

  var t = new bootstrap.Toast(toast, { delay: 4000 });
  t.show();

  // cuando se oculta, lo borramos para no llenar la página
  toast.addEventListener('hidden.bs.toast', function () {
    toast.remove();
  });
}

// Oculta todos los toast que estén visibles
function ocultarToasts() {
  document.querySelectorAll('#zona-toasts .toast').forEach(function (t) {
    bootstrap.Toast.getOrCreateInstance(t).hide();
  });
}
