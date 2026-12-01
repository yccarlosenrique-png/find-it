-- Filtro de pandoc para exportar la documentación de Find It a Word.
-- 1) Imágenes sueltas: 7 cm de ancho; imágenes dentro de tablas: 4 cm.
-- 2) <br> dentro de tablas se convierte en salto de línea.
-- 3) Tablas con capturas: el título de cada columna pasa a la misma celda que la
--    imagen, para que Word no deje el título solo al final de una página.

function Image(img)
  img.attributes.width = '7cm'
  return img
end

function RawInline(el)
  if el.format == 'html' and el.text:match('^<br%s*/?>$') then
    return pandoc.LineBreak()
  end
end

local function has_image(blocks)
  local found = false
  pandoc.walk_block(pandoc.Div(blocks), { Image = function() found = true end })
  return found
end

function Table(t)
  t = pandoc.walk_block(t, {
    Image = function(img)
      img.attributes.width = '4cm'
      return img
    end,
  })

  local body = t.bodies[1]
  local head_rows = t.head.rows
  if not body or #head_rows == 0 or #body.body == 0 then return t end
  local first = body.body[1]
  local any_img = false
  for _, cell in ipairs(first.cells) do
    if has_image(cell.contents) then any_img = true end
  end
  if not any_img then return t end

  -- Copia el texto del encabezado (en negrita) al inicio de cada celda de la primera fila.
  local head_cells = head_rows[1].cells
  for i, cell in ipairs(first.cells) do
    local hc = head_cells[i]
    if hc then
      local title = pandoc.utils.stringify(hc.contents)
      if title ~= '' then
        table.insert(cell.contents, 1, pandoc.Para({ pandoc.Strong({ pandoc.Str(title) }) }))
      end
    end
  end
  t.head.rows = {}
  return t
end
