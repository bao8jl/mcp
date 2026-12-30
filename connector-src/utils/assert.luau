-- assert without the line of this connector in front of the message.
return function(value, message)
    if not value then error(message, 0) end
    return value
end
