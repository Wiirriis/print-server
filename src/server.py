from flask import Flask, render_template_string, request, jsonify
import os
import subprocess
import threading
from queue import Queue
from datetime import datetime
import tempfile
import time
import win32print
import configparser
import sys

config = configparser.ConfigParser()
config_path = os.path.join(os.path.dirname(sys.executable if getattr(sys, 'frozen', False) else __file__), 'config.ini')

if os.path.exists(config_path):
    config.read(config_path)
    PRINTER_NAME = config.get('Printer', 'name', fallback='Canon GX3000 Series')
    PDF_FOLDER = config.get('Printer', 'pdf_folder', fallback=r'C:\manuales')
    HOST = config.get('Server', 'host', fallback='0.0.0.0')
    PORT = config.getint('Server', 'port', fallback=5000)
    GHOSTSCRIPT_PATH = config.get('Ghostscript', 'path', fallback=r'C:\Program Files\gs\gs10.06.0\bin\gswin64c.exe')
else:
    PRINTER_NAME = "Canon GX3000 Series"
    PDF_FOLDER = r"C:\manuales"
    HOST = "0.0.0.0"
    PORT = 5000
    GHOSTSCRIPT_PATH = r'C:\Program Files\gs\gs10.06.0\bin\gswin64c.exe'

app = Flask(__name__)

print_queue = Queue()
jobs = []
jobs_lock = threading.Lock()

class PrintJob:
    def __init__(self, file_name, copies, grayscale=False, duplex=False):
        self.id = len(jobs) + 1
        self.file_name = file_name
        self.copies = copies
        self.grayscale = grayscale
        self.duplex = duplex
        self.status = "pendiente"
        self.created_at = datetime.now()
        self.print_job_ids = []

def get_pdf_files():
    if not os.path.exists(PDF_FOLDER):
        os.makedirs(PDF_FOLDER)
        return []
    return [f for f in os.listdir(PDF_FOLDER) if f.lower().endswith('.pdf')]

def check_printer_queue():
    try:
        hprinter = win32print.OpenPrinter(PRINTER_NAME)
        try:
            print_jobs = win32print.EnumJobs(hprinter, 0, -1, 1)
            job_ids = [pj['JobId'] for pj in print_jobs]
            return job_ids
        finally:
            win32print.ClosePrinter(hprinter)
    except:
        return []

def print_worker():
    while True:
        job = print_queue.get()
        if job is None:
            break

        with jobs_lock:
            job.status = "imprimiendo"

        file_path = os.path.join(PDF_FOLDER, job.file_name)

        temp_pdf = None
        try:
            temp_pdf = tempfile.NamedTemporaryFile(suffix='.pdf', delete=False)
            temp_pdf.close()

            gs_convert = [
                GHOSTSCRIPT_PATH,
                '-dBATCH',
                '-dNOPAUSE',
                '-sDEVICE=pdfwrite',
                '-sPAPERSIZE=letter',
                '-dFIXEDMEDIA',
                '-dPDFFitPage'
            ]

            if job.grayscale:
                gs_convert.extend([
                    '-sColorConversionStrategy=Gray',
                    '-dProcessColorModel=/DeviceGray',
                    '-sColorConversionStrategyForImages=Gray'
                ])

            gs_convert.extend([
                '-sOutputFile=' + temp_pdf.name,
                file_path
            ])

            subprocess.run(gs_convert, check=True, capture_output=True)

            queue_before = check_printer_queue()

            for i in range(job.copies):
                gs_print_cmd = [
                    GHOSTSCRIPT_PATH,
                    '-dPrinted',
                    '-dBATCH',
                    '-dNOPAUSE',
                    '-dNOSAFER',
                    '-sPAPERSIZE=letter',
                    '-dFIXEDMEDIA',
                    '-dNumCopies=1',
                    '-sDEVICE=mswinpr2',
                    '-dDuplex=true' if job.duplex else '-dDuplex=false',
                    f'-sOutputFile=%printer%{PRINTER_NAME}',
                    temp_pdf.name
                ]

                subprocess.run(gs_print_cmd, check=True, capture_output=True)
                time.sleep(1)

            time.sleep(2)
            queue_after = check_printer_queue()
            new_jobs = [jid for jid in queue_after if jid not in queue_before]

            with jobs_lock:
                job.print_job_ids.extend(new_jobs)

            while True:
                current_queue = check_printer_queue()
                still_printing = any(jid in current_queue for jid in job.print_job_ids)

                if not still_printing:
                    break

                time.sleep(3)

        except Exception as e:
            print(f"Error printing: {e}")
        finally:
            if temp_pdf:
                try:
                    os.unlink(temp_pdf.name)
                except:
                    pass

        with jobs_lock:
            job.status = "completado"

        print_queue.task_done()

worker_thread = threading.Thread(target=print_worker, daemon=True)
worker_thread.start()

HTML_TEMPLATE = '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Print Server</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: Arial, sans-serif;
            background: #f5f5f5;
            padding: 15px;
        }
        .container {
            max-width: 900px;
            margin: 0 auto;
            background: white;
            padding: 20px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 {
            color: #333;
            margin-bottom: 25px;
            text-align: center;
            font-size: 24px;
        }
        .form-group {
            margin-bottom: 20px;
        }
        label {
            display: block;
            margin-bottom: 8px;
            color: #555;
            font-weight: bold;
            font-size: 16px;
        }
        select, input[type="number"] {
            width: 100%;
            padding: 14px;
            border: 1px solid #ddd;
            border-radius: 4px;
            font-size: 16px;
        }
        button {
            background: #007bff;
            color: white;
            padding: 16px 30px;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            font-size: 18px;
            width: 100%;
            margin-top: 10px;
        }
        button:hover {
            background: #0056b3;
        }
        .toggle-group {
            display: flex;
            gap: 15px;
            margin-bottom: 20px;
            flex-wrap: wrap;
        }
        .toggle-item {
            flex: 1;
            min-width: 140px;
            padding-right: 8px;
        }
        .toggle-switch {
            position: relative;
            display: inline-block;
            width: 60px;
            height: 32px;
        }
        .toggle-switch input {
            opacity: 0;
            width: 0;
            height: 0;
        }
        .slider {
            position: absolute;
            cursor: pointer;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            background-color: #ccc;
            transition: .4s;
            border-radius: 32px;
        }
        .slider:before {
            position: absolute;
            content: "";
            height: 24px;
            width: 24px;
            left: 4px;
            bottom: 4px;
            background-color: white;
            transition: .4s;
            border-radius: 50%;
        }
        input:checked + .slider {
            background-color: #007bff;
        }
        input:checked + .slider:before {
            transform: translateX(28px);
        }
        .toggle-label {
            display: flex;
            align-items: center;
            gap: 12px;
            font-size: 16px;
        }
        .status {
            margin-top: 30px;
            padding: 20px;
            background: #f8f9fa;
            border-radius: 4px;
        }
        .status h2 {
            color: #333;
            margin-bottom: 15px;
            font-size: 20px;
        }
        .status-item {
            display: flex;
            justify-content: space-between;
            padding: 12px 0;
            border-bottom: 1px solid #dee2e6;
            font-size: 16px;
        }
        .status-item:last-child {
            border-bottom: none;
        }
        .badge {
            padding: 6px 14px;
            border-radius: 12px;
            font-size: 14px;
            font-weight: bold;
        }
        .badge-pending {
            background: #ffc107;
            color: #000;
        }
        .badge-printing {
            background: #007bff;
            color: white;
        }
        .badge-completed {
            background: #28a745;
            color: white;
        }
        .notification {
            display: none;
            position: fixed;
            top: 20px;
            right: 20px;
            left: 20px;
            background: #28a745;
            color: white;
            padding: 20px;
            border-radius: 4px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.2);
            z-index: 1000;
            font-size: 16px;
            animation: slideIn 0.3s ease;
            text-align: center;
        }
        @keyframes slideIn {
            from {
                transform: translateY(-100px);
                opacity: 0;
            }
            to {
                transform: translateY(0);
                opacity: 1;
            }
        }
        .jobs-list {
            margin-top: 15px;
        }
        .job-item {
            padding: 12px;
            background: white;
            margin-bottom: 8px;
            border-radius: 4px;
            display: flex;
            justify-content: space-between;
            align-items: center;
            gap: 10px;
            flex-wrap: wrap;
            font-size: 15px;
        }

        @media (min-width: 768px) {
            body {
                padding: 20px;
            }
            .container {
                padding: 30px;
            }
            h1 {
                font-size: 28px;
                margin-bottom: 30px;
            }
            .notification {
                left: auto;
                right: 20px;
                max-width: 400px;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Servidor de Impresión</h1>

        <form method="POST" action="/print">
            <div class="form-group">
                <label>Seleccionar PDF:</label>
                <select name="file" required>
                    <option value="">-- Seleccione un archivo --</option>
                    {% for pdf in pdfs %}
                    <option value="{{ pdf }}">{{ pdf }}</option>
                    {% endfor %}
                </select>
            </div>

            <div class="form-group">
                <label>Número de copias:</label>
                <input type="number" name="copies" min="1" max="100" value="1" required>
            </div>

            <div class="toggle-group">
                <div class="toggle-item">
                    <label class="toggle-label">
                        <span>Escala de grises</span>
                        <label class="toggle-switch">
                            <input type="checkbox" name="grayscale" value="1" checked>
                            <span class="slider"></span>
                        </label>
                    </label>
                </div>
                <div class="toggle-item">
                    <label class="toggle-label">
                        <span>Impresión duplex</span>
                        <label class="toggle-switch">
                            <input type="checkbox" name="duplex" value="1" checked>
                            <span class="slider"></span>
                        </label>
                    </label>
                </div>
            </div>

            <button type="submit">Imprimir</button>
        </form>

        <div class="status">
            <h2>Estado de Trabajos</h2>
            <div class="status-item">
                <span>Pendientes:</span>
                <span id="pending-count">0</span>
            </div>
            <div class="status-item">
                <span>Imprimiendo:</span>
                <span id="printing-count">0</span>
            </div>
            <div class="status-item">
                <span>Completados:</span>
                <span id="completed-count">0</span>
            </div>

            <div class="jobs-list" id="jobs-list"></div>
        </div>
    </div>

    <div class="notification" id="notification">
        ¡Todas las impresiones han sido completadas!
    </div>

    <script>
        let previousPending = 0;
        let previousPrinting = 0;

        function updateStatus() {
            fetch('/status')
                .then(response => response.json())
                .then(data => {
                    document.getElementById('pending-count').textContent = data.pending;
                    document.getElementById('printing-count').textContent = data.printing;
                    document.getElementById('completed-count').textContent = data.completed;

                    const jobsList = document.getElementById('jobs-list');
                    jobsList.innerHTML = '';

                    data.jobs.forEach(job => {
                        const jobDiv = document.createElement('div');
                        jobDiv.className = 'job-item';

                        let badgeClass = 'badge-pending';
                        if (job.status === 'imprimiendo') badgeClass = 'badge-printing';
                        if (job.status === 'completado') badgeClass = 'badge-completed';

                        jobDiv.innerHTML = `
                            <span>${job.file_name} (${job.copies} copias)</span>
                            <span class="badge ${badgeClass}">${job.status}</span>
                        `;
                        jobsList.appendChild(jobDiv);
                    });

                    if (data.total > 0 && data.pending === 0 && data.printing === 0 &&
                        (previousPending > 0 || previousPrinting > 0)) {
                        showNotification();
                    }

                    previousPending = data.pending;
                    previousPrinting = data.printing;
                });
        }

        function showNotification() {
            const notification = document.getElementById('notification');
            notification.style.display = 'block';
            setTimeout(() => {
                notification.style.display = 'none';
            }, 5000);
        }

        setInterval(updateStatus, 2000);
        updateStatus();
    </script>
</body>
</html>
'''

@app.route('/')
def index():
    pdfs = get_pdf_files()
    return render_template_string(HTML_TEMPLATE, pdfs=pdfs)

@app.route('/print', methods=['POST'])
def print_file():
    file_name = request.form.get('file')
    copies = int(request.form.get('copies', 1))
    grayscale = request.form.get('grayscale') == '1'
    duplex = request.form.get('duplex') == '1'

    if not file_name:
        return "No file selected", 400

    file_path = os.path.join(PDF_FOLDER, file_name)
    if not os.path.exists(file_path):
        return "File not found", 404

    job = PrintJob(file_name, copies, grayscale, duplex)

    with jobs_lock:
        jobs.append(job)

    print_queue.put(job)

    pdfs = get_pdf_files()
    return render_template_string(HTML_TEMPLATE, pdfs=pdfs)

@app.route('/status')
def status():
    with jobs_lock:
        pending = sum(1 for j in jobs if j.status == "pendiente")
        printing = sum(1 for j in jobs if j.status == "imprimiendo")
        completed = sum(1 for j in jobs if j.status == "completado")

        jobs_data = [
            {
                "id": j.id,
                "file_name": j.file_name,
                "copies": j.copies,
                "status": j.status
            }
            for j in jobs
        ]

    return jsonify({
        "pending": pending,
        "printing": printing,
        "completed": completed,
        "total": len(jobs),
        "jobs": jobs_data
    })

if __name__ == '__main__':
    app.run(host=HOST, port=PORT, debug=False)
