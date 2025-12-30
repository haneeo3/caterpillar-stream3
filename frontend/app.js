// Caterpillar Stream Frontend Application
// Simple JavaScript client for the serverless video platform

class CaterpillarStream {
    constructor() {
        // API Gateway endpoint will be dynamically configured after deployment
        this.apiBaseUrl = 'YOUR_API_GATEWAY_URL'; // Replace with actual API Gateway URL

        this.initializeElements();
        this.attachEventListeners();
        this.loadVideos();
    }

    initializeElements() {
        this.uploadArea = document.getElementById('uploadArea');
        this.fileInput = document.getElementById('fileInput');
        this.browseButton = document.getElementById('browseButton');
        this.progressBar = document.getElementById('progressBar');
        this.progressFill = document.getElementById('progressFill');
        this.uploadMessage = document.getElementById('uploadMessage');
        this.videosContainer = document.getElementById('videosContainer');
        this.videosMessage = document.getElementById('videosMessage');
        this.videoGrid = document.getElementById('videoGrid');
    }

    attachEventListeners() {
        // File input change
        this.fileInput.addEventListener('change', (e) => {
            if (e.target.files.length > 0) {
                this.handleFileSelection(e.target.files[0]);
            }
        });

        // Browse button click
        this.browseButton.addEventListener('click', () => {
            this.fileInput.click();
        });

        // Drag and drop
        this.uploadArea.addEventListener('dragover', (e) => {
            e.preventDefault();
            this.uploadArea.classList.add('dragover');
        });

        this.uploadArea.addEventListener('dragleave', () => {
            this.uploadArea.classList.remove('dragover');
        });

        this.uploadArea.addEventListener('drop', (e) => {
            e.preventDefault();
            this.uploadArea.classList.remove('dragover');

            const files = e.dataTransfer.files;
            if (files.length > 0) {
                this.handleFileSelection(files[0]);
            }
        });

        // Click to browse
        this.uploadArea.addEventListener('click', () => {
            this.fileInput.click();
        });
    }

    handleFileSelection(file) {
        // Validate file type
        const allowedTypes = ['video/mp4', 'video/mpeg', 'video/quicktime', 'video/x-msvideo', 'video/webm'];
        if (!allowedTypes.includes(file.type)) {
            this.showMessage('error', 'Please select a valid video file (MP4, MOV, AVI, WebM)');
            return;
        }

        // Validate file size (50MB limit)
        const maxSize = 50 * 1024 * 1024; // 50MB in bytes
        if (file.size > maxSize) {
            this.showMessage('error', 'File size must be under 50MB');
            return;
        }

        this.uploadVideo(file);
    }

    async uploadVideo(file) {
        try {
            this.showProgress(0);
            this.hideMessage();

            // Step 1: Get pre-signed URL
            this.showMessage('success', 'Getting upload URL...');

            const uploadUrlResponse = await fetch(`${this.apiBaseUrl}/upload-url`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                },
                body: JSON.stringify({
                    filename: file.name,
                    contentType: file.type
                })
            });

            if (!uploadUrlResponse.ok) {
                throw new Error('Failed to get upload URL');
            }

            const { uploadUrl, videoId } = await uploadUrlResponse.json();
            this.showProgress(25);

            // Step 2: Upload file to S3
            this.showMessage('success', 'Uploading video...');

            const uploadResponse = await fetch(uploadUrl, {
                method: 'PUT',
                headers: {
                    'Content-Type': file.type,
                },
                body: file
            });

            if (!uploadResponse.ok) {
                throw new Error('Failed to upload video');
            }

            this.showProgress(100);
            this.showMessage('success', `Video uploaded successfully! Video ID: ${videoId}`);

            // Refresh video list
            setTimeout(() => {
                this.loadVideos();
                this.hideProgress();
                this.fileInput.value = ''; // Reset file input
            }, 1000);

        } catch (error) {
            console.error('Upload error:', error);
            this.showMessage('error', `Upload failed: ${error.message}`);
            this.hideProgress();
        }
    }

    async loadVideos() {
        try {
            this.videosContainer.innerHTML = '<div class="loading">Loading videos...</div>';
            this.videoGrid.style.display = 'none';

            const response = await fetch(`${this.apiBaseUrl}/videos`);

            if (!response.ok) {
                throw new Error('Failed to load videos');
            }

            const data = await response.json();
            this.displayVideos(data.videos);

        } catch (error) {
            console.error('Load videos error:', error);
            this.videosContainer.innerHTML = '';
            this.showVideosMessage('error', `Failed to load videos: ${error.message}`);
        }
    }

    displayVideos(videos) {
        this.videosContainer.innerHTML = '';

        if (videos.length === 0) {
            this.videosContainer.innerHTML = '<div class="loading">No videos uploaded yet. Upload your first video above!</div>';
            this.videoGrid.style.display = 'none';
            return;
        }

        this.videoGrid.innerHTML = '';
        this.videoGrid.style.display = 'grid';

        videos.forEach(video => {
            const videoCard = this.createVideoCard(video);
            this.videoGrid.appendChild(videoCard);
        });
    }

    createVideoCard(video) {
        const card = document.createElement('div');
        card.className = 'video-card';

        // Format file size
        const sizeInMB = (video.size / (1024 * 1024)).toFixed(2);

        // Format upload date
        const uploadDate = new Date(video.uploadTimestamp).toLocaleDateString();

        card.innerHTML = `
            <video class="video-player" controls>
                <source src="${video.viewUrl}" type="${video.contentType}">
                Your browser does not support the video tag.
            </video>
            <div class="video-info">
                <strong>${video.originalFilename}</strong><br>
                <small>Size: ${sizeInMB} MB • Uploaded: ${uploadDate}</small>
            </div>
            <div class="video-actions">
                <button class="delete-button" onclick="app.deleteVideo('${video.videoId}')">
                    Delete Video
                </button>
            </div>
        `;

        return card;
    }

    async deleteVideo(videoId) {
        if (!confirm('Are you sure you want to delete this video? This action cannot be undone.')) {
            return;
        }

        try {
            const response = await fetch(`${this.apiBaseUrl}/video/${videoId}`, {
                method: 'DELETE'
            });

            if (!response.ok) {
                throw new Error('Failed to delete video');
            }

            this.showVideosMessage('success', 'Video deleted successfully');
            this.loadVideos(); // Refresh the list

        } catch (error) {
            console.error('Delete error:', error);
            this.showVideosMessage('error', `Failed to delete video: ${error.message}`);
        }
    }

    showProgress(percentage) {
        this.progressBar.style.display = 'block';
        this.progressFill.style.width = `${percentage}%`;
    }

    hideProgress() {
        this.progressBar.style.display = 'none';
        this.progressFill.style.width = '0%';
    }

    showMessage(type, message) {
        this.uploadMessage.className = `message ${type}`;
        this.uploadMessage.textContent = message;
        this.uploadMessage.style.display = 'block';
    }

    hideMessage() {
        this.uploadMessage.style.display = 'none';
    }

    showVideosMessage(type, message) {
        this.videosMessage.className = `message ${type}`;
        this.videosMessage.textContent = message;
        this.videosMessage.style.display = 'block';

        // Auto-hide success messages
        if (type === 'success') {
            setTimeout(() => {
                this.videosMessage.style.display = 'none';
            }, 3000);
        }
    }
}

// Initialize the application when the page loads
let app;
document.addEventListener('DOMContentLoaded', () => {
    app = new CaterpillarStream();
});

// Configuration helper for deployment
function configureAPI(apiGatewayUrl) {
    if (app) {
        app.apiBaseUrl = apiGatewayUrl;
        console.log('API configured:', apiGatewayUrl);
    } else {
        console.error('App not initialized yet');
    }
}