const SPREADSHEET_ID = 'CHANGE_THIS_TO_YOUR_ID'; 
const SHEET_NAME = 'Books';
const HEADERS = [
  'id',
  'isbn',
  'title',
  'authors',
  'publisher',
  'published_year',
  'cover_url',
  'reading_status',
  'is_borrowed',
  'borrower_name',
  'borrowed_at',
  'notes',
  'created_at',
  'updated_at'
];

function getBooksSheet_() {
  const ss = SpreadsheetApp.openById(SPREADSHEET_ID);
  let sheet = ss.getSheetByName(SHEET_NAME);
  if (!sheet) {
    sheet = ss.insertSheet(SHEET_NAME);
  }
  if (sheet.getLastRow() === 0) {
    sheet.appendRow(HEADERS);
  }
  return sheet;
}

function jsonResponse_(payload) {
  return ContentService.createTextOutput(JSON.stringify(payload))
    .setMimeType(ContentService.MimeType.JSON);
}

function errorResponse_(code, message) {
  return jsonResponse_({
    status: 'error',
    error: {
      code: code,
      message: message
    }
  });
}

function normalizeIsbn_(raw) {
  if (!raw) return '';
  return String(raw).replace(/[^0-9Xx]/g, '').toUpperCase();
}

function rowToBook_(row) {
  const obj = {};
  HEADERS.forEach(function (key, idx) {
    obj[key] = row[idx] !== undefined && row[idx] !== null ? row[idx] : '';
  });
  obj.isbn = normalizeIsbn_(obj.isbn);
  obj.title = String(obj.title || '');
  obj.authors = String(obj.authors || '');
  obj.publisher = String(obj.publisher || '');
  obj.published_year = String(obj.published_year || '');
  obj.cover_url = String(obj.cover_url || '');
  obj.reading_status = String(obj.reading_status || 'unread');
  obj.is_borrowed = obj.is_borrowed === true || String(obj.is_borrowed).toUpperCase() === 'TRUE';
  obj.borrower_name = obj.is_borrowed ? String(obj.borrower_name || '') : '';
  obj.borrowed_at = obj.is_borrowed ? String(obj.borrowed_at || '') : '';
  obj.notes = String(obj.notes || '');
  obj.created_at = String(obj.created_at || '');
  obj.updated_at = String(obj.updated_at || '');
  return obj;
}

function doGet(e) {
  try {
    const action = (e && e.parameter && e.parameter.action) ? String(e.parameter.action) : 'list';

    if (action === 'ping') {
      return jsonResponse_({
        status: 'ok',
        app: 'Biblio',
        timestamp: new Date().toISOString()
      });
    }

    if (action !== 'list') {
      return errorResponse_('VALIDATION_ERROR', 'Aksi GET tidak dikenali.');
    }

    const sheet = getBooksSheet_();
    const lastRow = sheet.getLastRow();
    if (lastRow <= 1) {
      return jsonResponse_({ status: 'ok', data: [] });
    }

    const values = sheet.getRange(2, 1, lastRow - 1, HEADERS.length).getValues();
    const books = values
      .filter(function (row) { return String(row[0] || '').trim() !== ''; })
      .map(rowToBook_);

    return jsonResponse_({ status: 'ok', data: books });
  } catch (err) {
    return errorResponse_('INTERNAL_ERROR', err.message || 'Gagal membaca data buku.');
  }
}

function doPost(e) {
  try {
    const rawBody = e && e.postData && e.postData.contents ? e.postData.contents : '{}';
    const body = JSON.parse(rawBody);
    const action = String(body.action || '');
    const data = body.data || {};

    const sheet = getBooksSheet_();

    if (action === 'create') {
      return handleCreate_(sheet, data);
    }
    if (action === 'update') {
      return handleUpdate_(sheet, data);
    }
    if (action === 'delete') {
      return handleDelete_(sheet, data);
    }

    return errorResponse_('VALIDATION_ERROR', 'Aksi POST tidak valid.');
  } catch (err) {
    return errorResponse_('INTERNAL_ERROR', err.message || 'Gagal memproses permintaan.');
  }
}

function handleCreate_(sheet, data) {
  const id = String(data.id || '').trim();
  const title = String(data.title || '').trim();
  const isbn = normalizeIsbn_(data.isbn);

  if (!id || !title) {
    return errorResponse_('VALIDATION_ERROR', 'ID dan judul buku wajib diisi.');
  }

  const lastRow = sheet.getLastRow();
  if (lastRow > 1) {
    const existingRows = sheet.getRange(2, 1, lastRow - 1, HEADERS.length).getValues();
    for (let i = 0; i < existingRows.length; i++) {
      const existingId = String(existingRows[i][0] || '').trim();
      const existingIsbn = normalizeIsbn_(existingRows[i][1]);
      if (existingId === id) {
        return errorResponse_('VALIDATION_ERROR', 'ID buku sudah digunakan.');
      }
      if (isbn && existingIsbn && existingIsbn === isbn) {
        return errorResponse_('DUPLICATE_ISBN', 'Buku dengan ISBN ini sudah ada di koleksi.');
      }
    }
  }

  const now = new Date().toISOString();
  const isBorrowed = data.is_borrowed === true;
  const newRow = [
    id,
    isbn,
    title,
    String(data.authors || '').trim(),
    String(data.publisher || '').trim(),
    String(data.published_year || '').trim(),
    String(data.cover_url || '').trim(),
    String(data.reading_status || 'unread'),
    isBorrowed,
    isBorrowed ? String(data.borrower_name || '').trim() : '',
    isBorrowed ? String(data.borrowed_at || '').trim() : '',
    String(data.notes || '').trim(),
    String(data.created_at || now),
    String(data.updated_at || now)
  ];

  sheet.appendRow(newRow);
  SpreadsheetApp.flush();
  return jsonResponse_({
    status: 'ok',
    data: {
      id: id,
      isbn: isbn,
      title: title,
      created_at: newRow[12],
      updated_at: newRow[13]
    }
  });
}

function handleUpdate_(sheet, data) {
  const id = String(data.id || '').trim();
  if (!id) {
    return errorResponse_('VALIDATION_ERROR', 'ID buku wajib disertakan untuk pembaruan.');
  }

  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) {
    return errorResponse_('NOT_FOUND', 'Buku tidak ditemukan.');
  }

  const range = sheet.getRange(2, 1, lastRow - 1, HEADERS.length);
  const rows = range.getValues();

  for (let i = 0; i < rows.length; i++) {
    if (String(rows[i][0] || '').trim() === id) {
      const targetRowIndex = i + 2;
      const current = rowToBook_(rows[i]);

      const nextTitle = data.title !== undefined ? String(data.title).trim() : current.title;
      if (!nextTitle) {
        return errorResponse_('VALIDATION_ERROR', 'Judul buku tidak boleh kosong.');
      }

      const nextIsbn = data.isbn !== undefined ? normalizeIsbn_(data.isbn) : current.isbn;
      if (nextIsbn) {
        for (let j = 0; j < rows.length; j++) {
          if (j === i) continue;
          if (normalizeIsbn_(rows[j][1]) === nextIsbn) {
            return errorResponse_('DUPLICATE_ISBN', 'ISBN sudah dipakai oleh buku lain.');
          }
        }
      }

      const nextBorrowed = data.is_borrowed !== undefined ? Boolean(data.is_borrowed) : current.is_borrowed;
      const nextBorrower = nextBorrowed
        ? (data.borrower_name !== undefined ? String(data.borrower_name).trim() : current.borrower_name)
        : '';
      const nextBorrowedAt = nextBorrowed
        ? (data.borrowed_at !== undefined ? String(data.borrowed_at).trim() : current.borrowed_at)
        : '';

      if (nextBorrowed && (!nextBorrower || !nextBorrowedAt)) {
        return errorResponse_('VALIDATION_ERROR', 'Nama peminjam dan tanggal pinjam wajib diisi saat dipinjam.');
      }

      const updatedAt = new Date().toISOString();
      const updatedRow = [
        id,
        nextIsbn,
        nextTitle,
        data.authors !== undefined ? String(data.authors).trim() : current.authors,
        data.publisher !== undefined ? String(data.publisher).trim() : current.publisher,
        data.published_year !== undefined ? String(data.published_year).trim() : current.published_year,
        data.cover_url !== undefined ? String(data.cover_url).trim() : current.cover_url,
        data.reading_status !== undefined ? String(data.reading_status) : current.reading_status,
        nextBorrowed,
        nextBorrower,
        nextBorrowedAt,
        data.notes !== undefined ? String(data.notes).trim() : current.notes,
        current.created_at || updatedAt,
        updatedAt
      ];

      sheet.getRange(targetRowIndex, 1, 1, HEADERS.length).setValues([updatedRow]);
      SpreadsheetApp.flush();
      return jsonResponse_({
        status: 'ok',
        data: {
          id: id,
          updated_at: updatedAt
        }
      });
    }
  }

  return errorResponse_('NOT_FOUND', 'Buku dengan ID tersebut tidak ditemukan.');
}

function handleDelete_(sheet, data) {
  const id = String(data.id || '').trim();
  if (!id) {
    return errorResponse_('VALIDATION_ERROR', 'ID buku wajib disertakan untuk penghapusan.');
  }

  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) {
    return errorResponse_('NOT_FOUND', 'Buku tidak ditemukan.');
  }

  const ids = sheet.getRange(2, 1, lastRow - 1, 1).getValues();
  for (let i = 0; i < ids.length; i++) {
    if (String(ids[i][0] || '').trim() === id) {
      sheet.deleteRow(i + 2);
      SpreadsheetApp.flush();
      return jsonResponse_({
        status: 'ok',
        data: {
          id: id,
          deleted: true
        }
      });
    }
  }

  return errorResponse_('NOT_FOUND', 'Buku dengan ID tersebut tidak ditemukan.');
}