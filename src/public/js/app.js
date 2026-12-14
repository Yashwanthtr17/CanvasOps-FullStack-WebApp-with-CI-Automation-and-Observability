(function () {
    const gallery = document.getElementById('gallery');
    const form = document.getElementById('add-painting-form');
    const message = document.getElementById('form-message');
    const submitButton = document.getElementById('submit-button');
    const statTotal = document.getElementById('stat-total');
    const statArtists = document.getElementById('stat-artists');
    const statYears = document.getElementById('stat-years');
    const galleryCount = document.getElementById('gallery-count');
    let messageTimer;

    function escapeHtml(value) {
        const div = document.createElement('div');
        div.textContent = value;
        return div.innerHTML;
    }

    function showMessage(text, type) {
        clearTimeout(messageTimer);
        message.textContent = text;
        message.className = type;

        // Restart the CSS animation when messages appear back-to-back.
        void message.offsetWidth;
        message.classList.add('show');

        messageTimer = setTimeout(() => {
            message.classList.remove('show');
        }, 4000);
    }

    async function readJson(response) {
        try {
            return await response.json();
        } catch (error) {
            return {};
        }
    }

    function updateStats(paintings) {
        const total = paintings.length;
        const artists = new Set(
            paintings.map((painting) => (painting.artist || '').trim()).filter(Boolean)
        ).size;
        const years = paintings
            .map((painting) => Number(painting.year))
            .filter((year) => Number.isFinite(year) && year > 0);
        const range = years.length ? Math.min(...years) + '–' + Math.max(...years) : '—';

        statTotal.textContent = total;
        statArtists.textContent = artists;
        statYears.textContent = range;
        galleryCount.textContent = total + (total === 1 ? ' piece' : ' pieces');
    }

    function cardTemplate(painting) {
        const id = escapeHtml(String(painting.id || ''));
        const title = escapeHtml(painting.title || '');
        const artist = escapeHtml(painting.artist || '');
        const hasYear = painting.year !== null && painting.year !== undefined && painting.year !== '';
        const year = hasYear ? escapeHtml(String(painting.year)) : '';
        const description = painting.description
            ? escapeHtml(painting.description).replace(/\r?\n/g, '<br>')
            : '';
        const imageUrl = painting.image_url ? escapeHtml(painting.image_url) : '';

        const media = imageUrl
            ? '<img src="' + imageUrl + '" alt="' + title + '" class="painting-image" loading="lazy" decoding="async">'
            : '<div class="painting-image-placeholder">No image</div>';
        const deleteButton =
            '<button type="button" class="painting-delete" data-id="' + id + '" ' +
            'aria-label="Delete ' + title + '" title="Delete painting">' +
            '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M6 19c0 1.1.9 2 2 2h8c1.1 0 2-.9 2-2V7H6v12zM19 4h-3.5l-1-1h-5l-1 1H5v2h14V4z"/></svg>' +
            '</button>';

        return '<article class="painting-card" data-id="' + id + '">' +
            '<div class="painting-media">' +
            media +
            deleteButton +
            (year ? '<span class="painting-year-badge">' + year + '</span>' : '') +
            '</div>' +
            '<div class="painting-body">' +
            '<p class="painting-artist">' + artist + '</p>' +
            '<h3 class="painting-title">' + title + '</h3>' +
            '<p class="painting-description">' + description + '</p>' +
            '</div>' +
            '</article>';
    }

    function renderGallery(paintings) {
        if (!paintings.length) {
            gallery.innerHTML =
                '<div class="empty-state"><strong>No paintings yet</strong>Add the first painting using the form.</div>';
            return;
        }

        gallery.innerHTML = paintings.map(cardTemplate).join('');
    }

    async function loadPaintings() {
        gallery.setAttribute('aria-busy', 'true');

        try {
            const response = await fetch('paintings.php', { cache: 'no-store' });
            const data = await readJson(response);

            if (!response.ok || !data.success) {
                throw new Error(data.error || 'Failed to load paintings');
            }

            const paintings = data.data || [];
            renderGallery(paintings);
            updateStats(paintings);
        } catch (error) {
            gallery.innerHTML =
                '<div class="empty-state empty-state-error"><strong>Unable to load paintings</strong>Please try again later.</div>';
            console.error(error);
        } finally {
            gallery.setAttribute('aria-busy', 'false');
        }
    }

    gallery.addEventListener('click', async (event) => {
        const button = event.target.closest('.painting-delete');
        if (!button) {
            return;
        }

        const id = button.dataset.id;
        if (!id || !window.confirm('Delete this painting? This cannot be undone.')) {
            return;
        }

        button.disabled = true;

        try {
            const response = await fetch('paintings.php?id=' + encodeURIComponent(id), {
                method: 'DELETE',
            });
            const data = await readJson(response);

            if (!response.ok || !data.success) {
                throw new Error(data.error || 'Failed to delete painting');
            }
        } catch (error) {
            showMessage(error.message || 'Could not delete painting.', 'error');
            button.disabled = false;
            return;
        }

        showMessage('Painting deleted.', 'success');
        await loadPaintings();
    });

    form.addEventListener('submit', async (event) => {
        event.preventDefault();

        const formData = new FormData(form);
        const payload = {
            title: (formData.get('title') || '').trim(),
            artist: (formData.get('artist') || '').trim(),
            year: formData.get('year') || undefined,
            image_url: formData.get('image_url') || undefined,
            description: formData.get('description') || undefined,
        };

        if (!payload.title || !payload.artist) {
            showMessage('Title and artist are required.', 'error');
            return;
        }

        // The form is novalidate so the custom message stays consistent;
        // check the browser's built-in URL and number rules here.
        if (!form.checkValidity()) {
            form.reportValidity();
            return;
        }

        submitButton.disabled = true;
        submitButton.textContent = 'Adding...';

        try {
            const response = await fetch('paintings.php', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(payload),
            });
            const data = await readJson(response);

            if (!response.ok || !data.success) {
                throw new Error(data.error || 'Failed to add painting');
            }

            showMessage('Painting added to the collection.', 'success');
            form.reset();
            await loadPaintings();
        } catch (error) {
            showMessage(error.message || 'An error occurred.', 'error');
        } finally {
            submitButton.disabled = false;
            submitButton.textContent = 'Add painting';
        }
    });

    // The server already rendered the first gallery, so do not fetch it again.
    // Only retry automatically when server-side rendering failed.
    if (gallery.querySelector('.empty-state-error')) {
        loadPaintings();
    }
})();
